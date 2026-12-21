import assert from "node:assert/strict";
import { Miniflare } from "miniflare";
import type { MiniflareOptions } from "miniflare";
import { build } from "esbuild";
import { z } from "zod";
import { randomUUID } from "node:crypto";
import { readFile, writeFile, mkdir } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { resolve, sep } from "node:path";
import { serve, type LocalServer } from "./native-http.ts";
import { readRuntimeResponse } from "./response-contract.ts";

// Failure modes (written before coverage): retention accepts malformed or impossible cohort events, is mixed into
// purchase totals, leaks identifying fields, or fails to appear in the token-protected report.
// Real usda-proxy worker and real AttributionLedger Durable Object in Miniflare on loopback. No production service,
// no secret beyond a report token created in memory. The fixture file is shared with the Swift tests.
const root = fileURLToPath(new URL("../../", import.meta.url));

const outputDir = resolve(process.env.QA_OUTPUT_DIR ?? `${root}/build/runtime-qa`);

const buildDir = resolve(root, "build");

if (outputDir !== buildDir && !outputDir.startsWith(`${buildDir}${sep}`)) {
  throw new Error("QA_OUTPUT_DIR must be under the repository's ignored build directory.");
}

await mkdir(outputDir, { recursive: true });

const eventBodySchema = z.object({
  event: z.string(), product: z.string(), ads: z.string(),
  v: z.number().optional(),
  campaignId: z.number().nullable().optional(), adGroupId: z.number().nullable().optional(), keywordId: z.number().nullable().optional(),
  claim: z.string().nullable().optional(), conversion: z.string().nullable().optional(), heard: z.string().nullable().optional(),
}).passthrough();

type EventBody = z.infer<typeof eventBodySchema>;

const fixturesSchema = z.object({
  valid: z.array(z.object({ name: z.string(), repeat: z.number().int().positive(), body: eventBodySchema })),
  invalid: z.array(z.object({ name: z.string(), body: eventBodySchema })),
});

const rowSchema = z.strictObject({
  day: z.string(), event: z.string(), product: z.string(), ads: z.string(),
  campaignId: z.number().nullable(), adGroupId: z.number().nullable(), keywordId: z.number().nullable(),
  claim: z.string().nullable(), conversion: z.string().nullable(), heard: z.string().nullable(), count: z.number(),
});

type Row = z.infer<typeof rowSchema>;

const retentionRowSchema = z.strictObject({ day: z.string(), cohortWeek: z.string(), activeDay: z.union([z.literal(0), z.literal(1), z.literal(7), z.literal(30)]), count: z.number() });

type RetentionRow = z.infer<typeof retentionRowSchema>;

type RetentionEvent = { v: 1; event: "active_day"; day: 0 | 1 | 7 | 30; cohortWeek: string };

const reportSchema = z.strictObject({ rows: z.array(rowSchema), retention: z.array(retentionRowSchema) });

const fixtures = fixturesSchema.parse(JSON.parse(await readFile(`${root}/cal-macro-trackerTests/Fixtures/attribution/events.json`, "utf8")));

const requests: { name: string; method: string; path: string; status: number }[] = [];

const checks: string[] = [];

const findings: string[] = [];

const runtimes: Miniflare[] = [];

const servers: LocalServer[] = [];

const eventsPath = "/v1/attribution/events";

const reportPath = "/v1/attribution/report";

async function runtime(limit: number) {
  const output = await build({ entryPoints: [`${root}/worker/usda-proxy/src/index.ts`], bundle: true, format: "esm", platform: "browser", external: ["cloudflare:workers"], write: false });
  const token = randomUUID() + randomUUID();

  const options: MiniflareOptions = {
    rootPath: resolve(outputDir, `attribution-runtime-${runtimes.length}`), cf: false, modules: true, script: output.outputFiles[0].text, compatibilityDate: "2026-05-01",
    outboundService: () => { throw new Error("Unmatched outbound traffic."); },
    bindings: { ATTRIBUTION_REPORT_TOKEN: token },
    ratelimits: { ATTRIBUTION_LIMITER: { namespace_id: "9931", simple: { limit, period: 60 } } },
    durableObjects: { ATTRIBUTION_LEDGER: { className: "AttributionLedger", useSQLite: true } },
  };

  const mf = new Miniflare(options);

  runtimes.push(mf);

  const server = serve({ hostname: "127.0.0.1", port: 0, async fetch(req) {
    const response = await mf.dispatchFetch(req.url, { redirect: "manual", method: req.method, headers: Object.fromEntries(req.headers), body: req.method === "GET" ? undefined : await req.arrayBuffer() });

    // A 204 must not carry a body, even an empty one.
    const body = response.status === 204 ? null : await response.arrayBuffer();

    return new Response(body, { status: response.status, headers: Object.fromEntries(response.headers) });
  } });

  servers.push(server);
  await server.ready;

  return { url: `http://127.0.0.1:${server.port}`, token };
}

async function call(name: string, url: string, path: string, init: RequestInit = {}) {
  const response = await readRuntimeResponse(await fetch(url + path, { ...init, redirect: "manual", signal: AbortSignal.timeout(12000) }));

  requests.push({ name, method: init.method ?? "GET", path: path.split("?")[0] ?? path, status: response.status });

  return response;
}

const postJSON = (body: EventBody | RetentionEvent) => ({ method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) });

const rowKey = (row: Omit<Row, "count">) => JSON.stringify([row.day, row.event, row.product, row.ads, row.campaignId, row.adGroupId, row.keywordId, row.claim, row.conversion, row.heard]);

let reportRows: Row[] = [];

let retentionRows: RetentionRow[] = [];

let expectedRows: Row[] = [];

try {
  const worker = await runtime(1000);
  const today = new Date().toISOString().slice(0, 10);

  for (const fixture of fixtures.valid) {
    for (let index = 0; index < fixture.repeat; index += 1) {
      const response = await call(fixture.name, worker.url, eventsPath, postJSON(fixture.body));

      assert.equal(response.status, 204, `${fixture.name} should be counted: ${response.text}`);
      assert.equal(response.text, "");
      assert.equal(response.headers.get("cache-control"), "no-store");
    }
  }

  checks.push(`${fixtures.valid.reduce((sum, fixture) => sum + fixture.repeat, 0)} valid fixture events accepted with 204`);

  for (const fixture of fixtures.invalid) {
    const response = await call(fixture.name, worker.url, eventsPath, postJSON(fixture.body));

    assert.equal(response.status, 400, `${fixture.name} should be rejected`);
    assert.deepEqual(response.decoded, { error: "bad_input" });
  }

  const cohortWeekDate = new Date();
  cohortWeekDate.setUTCHours(0, 0, 0, 0);
  cohortWeekDate.setUTCDate(cohortWeekDate.getUTCDate() - ((cohortWeekDate.getUTCDay() + 6) % 7));
  cohortWeekDate.setUTCDate(cohortWeekDate.getUTCDate() - 28);
  const cohortWeek = cohortWeekDate.toISOString().slice(0, 10);

  for (const day of [0, 1, 7, 30] as const) {
    const response = await call(`retention D${day}`, worker.url, eventsPath, postJSON({ v: 1, event: "active_day", day, cohortWeek }));
    assert.equal(response.status, 204, `retention D${day} should be counted: ${response.text}`);
    assert.equal(response.text, "");
  }

  const malformedRetention = await call("retention impossible receipt", worker.url, eventsPath, postJSON({ v: 1, event: "active_day", day: 30, cohortWeek: "2025-01-06" }));
  assert.equal(malformedRetention.status, 400);
  checks.push("D0, D1, D7 and D30 accepted; impossible old cohort rejected with 400");

  checks.push(`${fixtures.invalid.length} invalid fixtures rejected with 400 bad_input`);

  const range = `?from=${new Date(Date.now() - 86_400_000).toISOString().slice(0, 10)}&to=${new Date(Date.now() + 86_400_000).toISOString().slice(0, 10)}`;

  assert.equal((await call("report without token", worker.url, reportPath + range)).status, 404);
  assert.equal((await call("report with wrong token", worker.url, reportPath + range, { headers: { authorization: "Bearer wrong" } })).status, 404);
  checks.push("report answers 404 without a token and with a wrong token");

  const report = await call("report with token", worker.url, reportPath + range, { headers: { authorization: `Bearer ${worker.token}` } });

  assert.equal(report.status, 200);
  const parsedReport = reportSchema.parse(report.decoded);
  reportRows = parsedReport.rows;
  retentionRows = parsedReport.retention;

  const expected = new Map<string, Row>();

  for (const fixture of fixtures.valid) {
    const body = fixture.body;

    const row = {
      day: today, event: body.event, product: body.product, ads: body.ads,
      campaignId: body.campaignId ?? null, adGroupId: body.adGroupId ?? null, keywordId: body.keywordId ?? null,
      claim: body.claim ?? null, conversion: body.conversion ?? null, heard: body.heard ?? null,
    };

    const key = rowKey(row);

    expected.set(key, { ...row, count: (expected.get(key)?.count ?? 0) + fixture.repeat });
  }

  expectedRows = [...expected.values()];

  const byKey = (rows: Row[]) => new Map(rows.map((row) => [rowKey(row), row.count]));

  assert.deepEqual(byKey(reportRows), byKey(expectedRows));
  assert.equal(reportRows.length, expectedRows.length, "identical events share one row");
  assert.deepEqual(retentionRows, [0, 1, 7, 30].map((activeDay) => ({
    day: today,
    cohortWeek,
    activeDay,
    count: 1,
  })));
  checks.push("retention rows are additive, cohort-bucketed and contain only daily aggregate fields");
  checks.push(`report rows equal the expected counts (${reportRows.length} rows, no column beyond the schema)`);

  assert.equal((await call("report with a reversed range", worker.url, `${reportPath}?from=2026-12-31&to=2026-12-01`, { headers: { authorization: `Bearer ${worker.token}` } })).status, 400);
  checks.push("report rejects a reversed range with 400");

  const limited = await runtime(2);

  assert.equal((await call("limiter first", limited.url, eventsPath, postJSON(fixtures.valid[3]!.body))).status, 204);
  assert.equal((await call("limiter second", limited.url, eventsPath, postJSON(fixtures.valid[3]!.body))).status, 204);

  const third = await call("limiter third", limited.url, eventsPath, postJSON(fixtures.valid[3]!.body));

  assert.equal(third.status, 429);
  assert.equal(third.headers.get("retry-after"), "60");
  checks.push("per-client limiter answers 429 with Retry-After after its limit");
} catch (error) {
  findings.push(error instanceof Error ? `${error.name}: ${error.message}` : "Harness failure");
  process.exitCode = 1;
} finally {
  const cleanup = await Promise.allSettled([...servers.map((server) => server.stop()), ...runtimes.map((mf) => mf.dispose())]);
  const cleanupFailures = cleanup.filter((result) => result.status === "rejected").length;

  if (cleanupFailures > 0) { process.exitCode = 1; findings.push(`${cleanupFailures} resource cleanup failures.`); }

  const artifact = { result: process.exitCode ? "FAIL" : "PASS", requests, expectedRows, reportRows, retentionRows, checks, findings };

  await writeFile(`${outputDir}/attribution-e2e.json`, JSON.stringify(artifact, null, 2) + "\n");
  console.log(JSON.stringify(artifact, null, 2));
}
