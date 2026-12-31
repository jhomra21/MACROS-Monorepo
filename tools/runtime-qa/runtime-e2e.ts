import assert from "node:assert/strict";
import { Miniflare, createFetchMock } from "miniflare";
import type { MiniflareOptions } from "miniflare";
import { build } from "esbuild";
import * as jose from "jose";
import { z } from "zod";
import { createHash } from "node:crypto";
import { readFile, writeFile, mkdir } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { resolve, sep } from "node:path";
import { serve, type LocalServer } from "./native-http.ts";
import { assertIncompleteOpenFoodFactsItem, assertNoResponseLeak, readRuntimeResponse, responseBody, responseResults } from "./response-contract.ts";

const root = fileURLToPath(new URL("../../", import.meta.url));

const outputDir = resolve(process.env.QA_OUTPUT_DIR ?? `${root}/build/runtime-qa`);

const buildDir = resolve(root, "build");

if (outputDir !== buildDir && !outputDir.startsWith(`${buildDir}${sep}`)) {
  throw new Error("QA_OUTPUT_DIR must be under the repository's ignored build directory.");
}

await mkdir(outputDir, { recursive: true });

const fixtureTimers = new Set<ReturnType<typeof setTimeout>>();

const fixtureClosers = new Set<() => void>();

type FixturePhase = "headers" | "body" | "hang-headers" | "hang-body" | "success";

const fixturePayloadSchema = z.json();

type FixturePayload = z.infer<typeof fixturePayloadSchema>;

const fixturePhaseSchema = z.enum(["headers", "body", "hang-headers", "hang-body", "success"]);

const tokenResponseSchema = z.object({ token: z.string(), expiresAt: z.number() });

const jwksResponseSchema = z.object({
  keys: z.array(z.object({
    kty: z.literal("RSA"),
    n: z.string(),
    e: z.string(),
    kid: z.string(),
    alg: z.literal("RS256"),
    use: z.literal("sig"),
    d: z.string().optional(),
  })),
});

function fixtureResponse(data: FixturePayload, phase: FixturePhase, delayMs = 3600): Promise<Response> | Response {
  const text = JSON.stringify(data);

  if (phase === "success") return Response.json(data);

  // Deliberately stalled fixtures are settled at owner cleanup, never by real upstream.
  if (phase === "hang-headers") return new Promise(resolve => fixtureClosers.add(() => resolve(new Response(null, { status: 503 }))));

  if (phase === "hang-body") {
    let close: () => void;

    return new Response(new ReadableStream({
      start(controller) { close = () => controller.error(new Error("Fixture disposed.")); fixtureClosers.add(close); },
      cancel() { fixtureClosers.delete(close); },
    }), { headers: { "content-type": "application/json" } });
  }

  const later = (done: () => void) => { const timer = setTimeout(() => { fixtureTimers.delete(timer); done(); }, delayMs); fixtureTimers.add(timer);

 return timer; };

  if (phase === "headers") return new Promise(resolve => later(() => resolve(Response.json(data))));
  let timer: ReturnType<typeof setTimeout>;

  return new Response(new ReadableStream({ start(controller) { timer = later(() => { controller.enqueue(new TextEncoder().encode(text)); controller.close(); }); }, cancel() { clearTimeout(timer); fixtureTimers.delete(timer); } }), { headers: { "content-type": "application/json" } });
}

interface PhotoBucket {
  get(key: string): Promise<{ arrayBuffer(): Promise<ArrayBuffer> } | null>;
  put(key: string, value: Uint8Array, options: { httpMetadata: { contentType: string } }): Promise<object>;
}

const checks: { label: string; transport: string }[] = [];

const findings: string[] = [];

const timingDiagnostics: { label: string; elapsedMs: number }[] = [];

const runtimes: InstanceType<typeof Miniflare>[] = [];

const servers: LocalServer[] = [];

const mocks: ReturnType<typeof createFetchMock>[] = [];

let httpRequests = 0;

function pass(label: string) { checks.push({ label, transport: "native HTTP loopback -> Miniflare original worker" }); }

async function runtime(entry: string, options: Partial<MiniflareOptions>) {
  const output = await build({ entryPoints: [`${root}/${entry}`], bundle: true, format: "esm", platform: "browser", external: ["cloudflare:workers"], write: false });

  const runtimeOptions: MiniflareOptions = {
    rootPath: resolve(outputDir, `runtime-${runtimes.length}`), cf: false, modules: true, script: output.outputFiles[0].text, compatibilityDate: "2026-05-01",
  };

  if (options.fetchMock == null && options.outboundService == null) {
    runtimeOptions.outboundService = () => { throw new Error("Unmatched outbound traffic."); };
  }

  Object.assign(runtimeOptions, options);

  const mf = new Miniflare(runtimeOptions);

  runtimes.push(mf);

  const server = serve({ hostname: "127.0.0.1", port: 0, async fetch(req) {
    const response = await mf.dispatchFetch(req.url, { redirect: "manual", method: req.method, headers: Object.fromEntries(req.headers), body: req.method === "GET" ? undefined : await req.arrayBuffer() });

    return new Response(await response.arrayBuffer(), { status: response.status, headers: Object.fromEntries(response.headers) });
  } });

  servers.push(server);
  await server.ready;

  return {
    mf,
    url: `http://127.0.0.1:${server.port}`,
    setOptions: (patch: Partial<MiniflareOptions>) => mf.setOptions({ ...runtimeOptions, ...patch }),
  };
}

const post = (body: FixturePayload) => ({ method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) });

async function request(url: string, path: string, init?: RequestInit) {
  httpRequests++;
  const response = await fetch(url + path, { ...init, redirect: "manual", signal: AbortSignal.timeout(12000) });

  return readRuntimeResponse(response);
}

try {
  const section = process.env.QA_SECTION;
  const pair = await jose.generateKeyPair("RS256", { extractable: true });
  const jwk = { ...await jose.exportJWK(pair.publicKey), kid: "qa-key", alg: "RS256", use: "sig" };
  const profileKey = "A".repeat(32), raw = "B".repeat(32);
  const hash = createHash("sha256").update(`${profileKey}.${raw}`).digest("hex");
  let bootstrapMode: number | "malformed" | "invalid-shape" | "invalid-contract" = 200, bootstrapCalls = 0;
  let bootstrapPayload: FixturePayload;

  const bootstrap = async (req: Request) => {
    assert.equal(req.url, "https://bootstrap.qa.invalid/bootstrap");
    bootstrapCalls++;
    const bodyText = await req.text();
    const body = JSON.parse(bodyText);
    assert.equal(body.secretHash, hash); assert.equal(body.profileSecret, undefined); assert(!bodyText.includes(raw));

    const bootstrapStatusResult = z.number().safeParse(bootstrapMode);
    const bootstrapStatus = bootstrapStatusResult.success ? bootstrapStatusResult.data : 200;

    return new Response(bootstrapMode === "malformed" ? "{" : JSON.stringify(bootstrapMode === "invalid-shape" ? {} : bootstrapMode === "invalid-contract" ? bootstrapPayload : bootstrapMode === 200 ? { profileKey, displayName: "QA", deleted: false } : { secret: "upstream-private-detail" }),
      { status: bootstrapStatus, headers: { "content-type": "application/json" } });
  };

  const auth = await runtime("worker/auth/src/index.ts", { outboundService: bootstrap, bindings: {
    CONVEX_BOOTSTRAP_URL: "https://bootstrap.qa.invalid/bootstrap", CONVEX_BOOTSTRAP_SECRET: "qa-synthetic-only",
    JWT_PRIVATE_KEY_PKCS8: await jose.exportPKCS8(pair.privateKey), JWT_PUBLIC_JWKS: JSON.stringify({ keys: [jwk] }),
    JWT_ISSUER: "https://auth.qa.invalid", JWT_AUDIENCE: "convex", JWT_KEY_ID: "qa-key", ASTRO_REDIRECT_URL: "https://web.qa.invalid",
  } });

  const tokenResult = await request(auth.url, "/v1/token", post({ profileKey, profileSecret: raw }));
  assert.equal(tokenResult.status, 200);
  const token = tokenResponseSchema.parse(responseBody(tokenResult));
  const keys = jwksResponseSchema.parse(responseBody(await request(auth.url, "/.well-known/jwks.json")));
  assert.equal(keys.keys[0].d, undefined);
  const verified = await jose.jwtVerify(token.token, jose.createLocalJWKSet(keys), { issuer: "https://auth.qa.invalid", audience: "convex" });
  assert.equal(verified.payload.sub, profileKey); assert.equal(verified.protectedHeader.kid, "qa-key");
  assert.equal(verified.payload.exp! - verified.payload.iat!, 86400);
  assert.equal(token.expiresAt, verified.payload.exp! * 1000);
  pass("auth success, hashed bootstrap boundary, public JWKS and verified JWT claims");
  await assert.rejects(jose.jwtVerify(token.token, pair.publicKey, { audience: "wrong" }));
  await assert.rejects(jose.jwtVerify(token.token, pair.publicKey, { currentDate: new Date(verified.payload.exp! * 1000) }));
  const rotated = await jose.generateKeyPair("RS256");
  await assert.rejects(jose.jwtVerify(token.token, rotated.publicKey));
  pass("JWT wrong audience, exact expiry and different signing key rejected");

  for (const mode of [401, 500, "malformed"] as const) {
    bootstrapMode = mode;
    const result = await request(auth.url, "/v1/token", post({ profileKey, profileSecret: raw }));
    assert.equal(result.status, 500); assert.deepEqual(responseBody(result), { error: "Request failed." });
    pass(`auth upstream ${mode} generic failure`);
  }

  assert.equal(bootstrapCalls, 4);
  bootstrapMode = "invalid-shape";
  const invalidProfile = await request(auth.url, "/v1/token", post({ profileKey, profileSecret: raw }));

  if (section !== "deadlines" && section !== "auth-deadline") {
  assert.equal(invalidProfile.status, 500);
  assert.deepEqual(responseBody(invalidProfile), { error: "Request failed." });
  pass("invalid bootstrap object rejected");

  for (const payload of [null, [], { profileKey: "Z".repeat(32), displayName: "QA", deleted: false },
    { profileKey, displayName: "", deleted: false }, { profileKey, displayName: "x".repeat(41), deleted: false },
    { profileKey, displayName: "QA\u200b", deleted: false }, { profileKey, displayName: " QA ", deleted: false },
    { profileKey, displayName: "QA", deleted: "false" }, { profileKey, displayName: "QA", deleted: true }]) {
    bootstrapMode = "invalid-contract"; bootstrapPayload = payload;
    const rejected = await request(auth.url, "/v1/token", post({ profileKey, profileSecret: raw }));
    assert.equal(rejected.status, 500); assert.deepEqual(responseBody(rejected), { error: "Request failed." });
  }

  pass("bootstrap identity, normalized visible name and deletion contracts rejected");
  }


  const providers = createFetchMock(); providers.disableNetConnect(); mocks.push(providers);
  let mode = "success", upstreamCalls = 0;
  const offProduct = { code: "1234567890123", product_name: "QA cereal", brands: "QA", nutriments: { "energy-kcal_100g": 100, proteins_100g: 10, fat_100g: 2, carbohydrates_100g: 20 } };
  // FDC Branded shape (per-100 g foodNutrients, GRM unit) with the printed 20 g label values.
  const usdaLabel = { calories: 71.8, protein: 2.56, fat: 1.28, carbohydrates: 14.9 };
  const usdaFood = { fdcId: 42, description: "QA cereal", brandOwner: "QA FOODS, INC.", brandName: "QA", servingSize: 20, servingSizeUnit: "GRM", householdServingFullText: "3/4 cup (20g)", foodNutrients: [{ nutrientId: 1008, value: 359 }, { nutrientId: 1003, value: 12.82 }, { nutrientId: 1004, value: 6.41 }, { nutrientId: 1005, value: 74.36 }] };

  // Mirrors the app's SecondaryNutrientRepairKey: trimmed lowercase text, exact numbers.
  const repairText = (value: string | undefined) => value?.trim().toLowerCase() || undefined;

  const usdaRepairKey = z.object({ name: z.string(), brand: z.string().optional(), servingDescription: z.string(), gramsPerServing: z.number().optional(), caloriesPerServing: z.number(), proteinPerServing: z.number(), fatPerServing: z.number(), carbsPerServing: z.number() })
    .transform((food) => [repairText(food.name), repairText(food.brand), repairText(food.servingDescription), food.gramsPerServing, food.caloriesPerServing, food.proteinPerServing, food.fatPerServing, food.carbsPerServing]);

  const v2RepairKey = z.object({ name: z.string(), brand: z.string().optional(), servingDescription: z.string(), gramsPerServing: z.number().optional(), nutrition: z.object({ calories: z.number(), protein: z.number(), fat: z.number(), carbs: z.number() }) })
    .transform(({ nutrition, ...food }) => usdaRepairKey.parse({ ...food, caloriesPerServing: nutrition.calories, proteinPerServing: nutrition.protein, fatPerServing: nutrition.fat, carbsPerServing: nutrition.carbs }));

  const expectedUSDARepairKey = ["qa cereal", "qa foods", "3/4 cup (20g)", 20, Math.round(usdaLabel.calories), Math.round(usdaLabel.protein * 10) / 10, Math.round(usdaLabel.fat * 10) / 10, usdaLabel.carbohydrates];

  for (const origin of ["https://api.nal.usda.gov", "https://search.openfoodfacts.org", "https://world.openfoodfacts.org", "https://world.openfoodfacts.net"]) {
    providers.get(origin).intercept({ path: /.*/, method: origin.includes("usda") ? "POST" : "GET" }).reply((options) => {
      upstreamCalls++;

      if (mode === "malformed") return { statusCode: 200, data: "{" };

      if (/^\d+$/.test(mode)) return { statusCode: Number(mode), data: "private-provider-detail" };
      const barcode = options.path.includes("/product/");

      if (barcode && mode === "notfound-404") return { statusCode: 404, data: JSON.stringify({ code: "4099999999991", status: 0, status_verbose: "product not found" }), responseOptions: { headers: { "content-type": "application/json" } } };

      const data = mode === "invalid-collections"
        ? { foods: {}, hits: {}, products: {}, totalHits: 100, page_count: 1, count: 1 }
        : mode === "null-collections"
          ? { foods: null, hits: null, products: null, totalHits: 100, page_count: 4, count: 20 }
          : mode === "missing-collections"
            ? { totalHits: 100, page_count: 4, count: 20 }
            : mode === "mixed-off-hits" && origin.includes("openfoodfacts") && !options.path.includes("/cgi/")
              ? { hits: [{ ...offProduct, product_name: "Mixed QA cereal" }, null, "invalid", []], page_count: 1, timed_out: true }
        : barcode ? (mode === "notfound" ? {} : { product: offProduct })
        : origin.includes("usda") ? { foods: mode === "empty" ? [] : [usdaFood, { fdcId: 43, description: "QA cereal incomplete" }], totalHits: 100 }
        : options.path.includes("/cgi/") ? { products: mode === "empty" ? [] : [offProduct], count: 100 }
        : { hits: mode === "empty" ? [{ ...offProduct, product_name: "unrelated food" }] : [offProduct, offProduct, { code: "1234567890999", product_name: "QA cereal incomplete" }], page_count: 4 };

      return { statusCode: 200, data: JSON.stringify(data), responseOptions: { headers: { "content-type": "application/json" } } };
    }).persist();
  }

  const usda = await runtime("worker/usda-proxy/src/index.ts", {
    fetchMock: providers,
    bindings: { USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local", USDA_BUDGET_PER_MINUTE: "1000" },
    durableObjects: { USDA_BUDGET: { className: "UsdaBudget", useSQLite: true } },
  });

  const search = "/v1/usda/search?q=QA%20cereal&pageSize=2";
  const result = await request(usda.url, search);
  assert.equal(result.status, 200); assert.equal(responseResults(result).length, 1); assert.equal(responseBody(result).hasMore, true);
  assert.equal(responseResults(result)[0].fdcId, 42);
  const calls = upstreamCalls; await request(usda.url, search); assert.equal(upstreamCalls, calls);
  await request(usda.url, "/v1/usda/search?q=otherquery&pageSize=2");
  assert(upstreamCalls > calls);
  const pageCalls = upstreamCalls;
  await request(usda.url, "/v1/usda/search?q=QA%20cereal&pageSize=2&page=2");
  assert(upstreamCalls > pageCalls);
  assert.deepEqual(usdaRepairKey.parse(responseResults(result)[0]), expectedUSDARepairKey);
  pass("USDA complete nutrition, incomplete result filtered, pagination and real runtime cache hit");
  const off = await request(usda.url, "/v1/packaged-foods/search?q=QA%20cereal&provider=openFoodFacts");
  assert.equal(off.status, 200); assert.equal(responseResults(off).length, 2); assert.equal(responseBody(off).resolvedProvider, "openFoodFacts");
  assertIncompleteOpenFoodFactsItem(off);
  const offCalls = upstreamCalls; await request(usda.url, "/v1/packaged-foods/search?q=QA%20cereal&provider=openFoodFacts"); assert.equal(upstreamCalls, offCalls);
  const isolated = await request(usda.url, "/v1/packaged-foods/search?q=QA%20cereal&provider=usda");
  assert.equal(responseBody(isolated).resolvedProvider, "usda"); assert(upstreamCalls > offCalls);
  pass("OFF positive deduplication/cache and cross-provider cache isolation");

  const routeLimiter = await runtime("worker/usda-proxy/src/index.ts", {
    fetchMock: providers,
    bindings: { USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local" },
    ratelimits: {
      PACKAGED_SEARCH_LIMITER: { namespace_id: "9901", simple: { limit: 1, period: 60 } },
      BARCODE_LIMITER: { namespace_id: "9902", simple: { limit: 1, period: 60 } },
      USDA_SEARCH_LIMITER: { namespace_id: "9903", simple: { limit: 1, period: 60 } },
    },
    durableObjects: { USDA_BUDGET: { className: "UsdaBudget", useSQLite: true } },
  });

  const cachedSearchPath = "/v1/packaged-foods/search?q=route%20limiter&provider=openFoodFacts";
  assert.equal((await request(routeLimiter.url, cachedSearchPath)).status, 200);
  const cachedAgain = await request(routeLimiter.url, cachedSearchPath);
  assert.equal(cachedAgain.status, 200);
  const limitedRouteResponse = await request(routeLimiter.url, "/v1/packaged-foods/search?q=another%20limiter&provider=openFoodFacts");
  assert.equal(limitedRouteResponse.status, 429);
  assert.equal(limitedRouteResponse.headers.get("Retry-After"), "60");
  assert.deepEqual(responseBody(limitedRouteResponse), { error: "Too many requests. Please try again in a minute." });
  assert.equal(cachedAgain.headers.get("Cache-Control")?.startsWith("public"), true);
  pass("route limiter returns 429 while cache hits bypass the limiter");

  type MealPhotoOutput = {
    status: "ok" | "packaged";
    foods: { name: string; grams: number; lowGrams: number; highGrams: number; preparation: null; hiddenFatLikely: false; volumeMl: null; foodKey: null }[];
    mealName?: unknown;
    product?: { brand: string; name: string; variant: string; size: string };
  };

  let mealPhotoOutput: MealPhotoOutput = {
    status: "ok",
    mealName: "Rice and beans",
    foods: [
      { name: "QA rice", grams: 3201, lowGrams: 100, highGrams: 200, preparation: null, hiddenFatLikely: false, volumeMl: null, foodKey: null },
      { name: "QA beans", grams: 100, lowGrams: 50, highGrams: 150, preparation: null, hiddenFatLikely: false, volumeMl: null, foodKey: null },
    ],
  };

  providers.get("https://gemini.qa.invalid").intercept({ path: /.*/, method: "POST" }).reply(() => ({
    statusCode: 200,
    data: JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify(mealPhotoOutput) }] } }] }),
    responseOptions: { headers: { "content-type": "application/json" } },
  })).persist();

  const mealPhoto = await runtime("worker/usda-proxy/src/index.ts", {
    fetchMock: providers,
    bindings: {
      USDA_API_KEY: "qa-only",
      OPEN_FOOD_FACTS_USER_AGENT: "QA-local",
      GEMINI_API_KEY: "qa-only",
      GEMINI_BASE_URL: "https://gemini.qa.invalid",
    },
    ratelimits: {
      PACKAGED_SEARCH_LIMITER: { namespace_id: "9911", simple: { limit: 30, period: 60 } },
      BARCODE_LIMITER: { namespace_id: "9912", simple: { limit: 60, period: 60 } },
      USDA_SEARCH_LIMITER: { namespace_id: "9913", simple: { limit: 10, period: 60 } },
      MEAL_PHOTO_LIMITER: { namespace_id: "9914", simple: { limit: 20, period: 60 } },
    },
    durableObjects: {
      USDA_BUDGET: { className: "UsdaBudget", useSQLite: true },
      MEAL_PHOTO_DAILY: { className: "MealPhotoDaily", useSQLite: true },
    },
  });

  const mealPhotoPath = "/v1/meal-photo/estimate";

  const missingInstall = await request(mealPhoto.url, mealPhotoPath, {
    method: "POST", headers: { "content-type": "image/jpeg" }, body: new Uint8Array([1]),
  });

  assert.equal(missingInstall.status, 400);
  assert.deepEqual(responseBody(missingInstall), { error: "missing_install_id" });

  const unsupportedImage = await request(mealPhoto.url, mealPhotoPath, {
    method: "POST", headers: { "content-type": "image/png", "x-macros-install-id": "00000000-0000-4000-8000-000000000001" }, body: new Uint8Array([1]),
  });

  assert.equal(unsupportedImage.status, 415);

  const estimate = await request(mealPhoto.url, mealPhotoPath, {
    method: "POST",
    headers: { "content-type": "image/jpeg", "x-macros-install-id": "00000000-0000-4000-8000-000000000001" },
    body: new Uint8Array([0xff, 0xd8, 0xff]),
  });

  assert.equal(estimate.status, 200);
  assert.equal(estimate.headers.get("Cache-Control"), "no-store");
  const mealPhotoFoods = responseBody(estimate).foods;
  assert(Array.isArray(mealPhotoFoods));
  assert.equal(mealPhotoFoods[0]?.grams, 3000);
  assert.equal("foodKey" in mealPhotoFoods[0]!, false);
  assert.equal(responseBody(estimate).mealName, "Rice and beans");
  assert.equal(mealPhotoFoods[0]?.hiddenFat, null, "omitted hidden fat is normalized to null");
  assert.equal(responseBody(estimate).product, null, "product data is ignored for ordinary meal photos");
  pass("meal photo rejects missing/unsupported input and sanitizes meal name and missing hidden fat from mocked Gemini");

  mealPhotoOutput = {
    status: "packaged",
    foods: [],
    product: { brand: " High Noon ", name: "Vodka Seltzer", variant: "Peach", size: "12 fl oz" },
  };

  const packagedWithProduct = await request(mealPhoto.url, mealPhotoPath, {
    method: "POST",
    headers: { "content-type": "image/jpeg", "x-macros-install-id": "00000000-0000-4000-8000-000000000011" },
    body: new Uint8Array([0xff, 0xd8, 0xff]),
  });

  assert.equal(packagedWithProduct.status, 200);
  assert.deepEqual(responseBody(packagedWithProduct).product, { brand: "High Noon", name: "Vodka Seltzer", variant: "Peach", size: "12 fl oz" });
  assert.equal(packagedWithProduct.headers.get("Cache-Control"), "no-store");

  mealPhotoOutput = { status: "packaged", foods: [] };

  const packagedWithoutProduct = await request(mealPhoto.url, mealPhotoPath, {
    method: "POST",
    headers: { "content-type": "image/jpeg", "x-macros-install-id": "00000000-0000-4000-8000-000000000012" },
    body: new Uint8Array([0xff, 0xd8, 0xff]),
  });

  assert.equal(packagedWithoutProduct.status, 200);
  assert.equal(responseBody(packagedWithoutProduct).product, null);
  pass("packaged meal photo returns visible product text when available and null otherwise");

  // Ways generic matching can fail, written before the matcher: wrong food family (lemon -> lemon cookie),
  // sweet vs savory (cherry tomato -> cherry pie), plural/singular (tomatoes/tomato, fries/fry),
  // preparation mismatch (grilled vs fried, raw vs cooked produce), qualifier-only match (spaghetti sauce for spaghetti),
  // empty/unknown/very long names, and punctuation or markup in model text.
  type GeminiFood = { name: string; genericName: string | null; grams: number; lowGrams: null; highGrams: null; preparation: string | null; hiddenFatLikely: false; volumeMl: null; foodKey: null };

  const geminiFoods = (foods: GeminiFood[]) => ({
    statusCode: 200,
    data: JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ status: "ok", foods }) }] } }] }),
    responseOptions: { headers: { "content-type": "application/json" } },
  });

  const plate = (name: string, genericName: string | null, preparation: string | null, grams = 100): GeminiFood => (
    { name, genericName, grams, lowGrams: null, highGrams: null, preparation, hiddenFatLikely: false, volumeMl: null, foodKey: null }
  );

  // [name, genericName, preparation, expected family, min kcal/100 g, max kcal/100 g]
  const plateExpectations: [string, string, string | null, RegExp, number, number][] = [
    ["Lemon wedge", "Lemon, raw", null, /^Lemon, raw/, 20, 40],
    ["Cherry tomatoes", "Tomatoes, raw", null, /^Tomatoes, raw/, 10, 30],
    ["Avocado", "Avocado, raw", null, /^Avocado, raw/, 140, 180],
    ["Mixed greens", "Lettuce, raw", null, /^Lettuce, raw/, 10, 25],
    ["Grilled salmon", "Fish, salmon, grilled", "grilled", /salmon/i, 150, 280],
    ["Brown rice", "Rice, brown, cooked", "cooked", /^Rice, brown, cooked/, 100, 130],
    ["White rice", "Rice, white, cooked", "cooked", /^Rice, white, cooked/, 100, 140],
    ["French fries", "Potato, french fries, restaurant", "fried", /french fries/i, 250, 350],
    ["Cheeseburger", "Cheeseburger, plain, on bun", null, /^Cheeseburger/, 200, 320],
    ["Spaghetti with meat sauce", "Spaghetti with meat sauce", "cooked", /^Spaghetti with meat sauce/, 90, 160],
    ["Olive oil", "Olive oil", null, /^Olive oil/, 850, 900],
    ["Scrambled eggs", "Eggs, scrambled", "scrambled", /scrambled egg/i, 130, 220],
    ["Grilled chicken breast", "Chicken breast, grilled", "grilled", /^Chicken breast/, 150, 230],
    ["Steamed broccoli", "Broccoli, steamed", "steamed", /^Broccoli, (?:NS as to form, )?cooked/, 20, 80],
  ];

  const plateEdgeCases = [
    plate("Lemon wedge", null, null),
    plate("Zzyzx blorp", "Zzyzx blorp", null),
    plate("Lemon, raw!!! (fresh) <b>100%</b>", null, null),
    plate("Cherry tomatoes", null, null, 50),
    plate("Grilled seasoned golden crispy ".repeat(4).slice(0, 120), null, null),
    plate("Cookie", "Lemon, raw", null),
  ];

  let geminiCalls = 0;
  const matchMock = createFetchMock(); matchMock.disableNetConnect(); mocks.push(matchMock);
  matchMock.get("https://gemini.qa.invalid").intercept({ path: /.*/, method: "POST" }).reply(() => {
    geminiCalls += 1;

    return geminiFoods(geminiCalls === 1 ? plateExpectations.map(([name, genericName, preparation]) => plate(name, genericName, preparation)) : plateEdgeCases);
  }).times(2);

  const matchRuntime = await runtime("worker/usda-proxy/src/index.ts", {
    fetchMock: matchMock,
    bindings: { USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local", GEMINI_API_KEY: "qa-only", GEMINI_BASE_URL: "https://gemini.qa.invalid" },
    ratelimits: {
      PACKAGED_SEARCH_LIMITER: { namespace_id: "9921", simple: { limit: 30, period: 60 } },
      BARCODE_LIMITER: { namespace_id: "9922", simple: { limit: 60, period: 60 } },
      USDA_SEARCH_LIMITER: { namespace_id: "9923", simple: { limit: 10, period: 60 } },
      MEAL_PHOTO_LIMITER: { namespace_id: "9924", simple: { limit: 20, period: 60 } },
    },
    durableObjects: {
      USDA_BUDGET: { className: "UsdaBudget", useSQLite: true },
      MEAL_PHOTO_DAILY: { className: "MealPhotoDaily", useSQLite: true },
    },
  });

  const estimatePhoto = () => request(matchRuntime.url, mealPhotoPath, {
    method: "POST",
    headers: { "content-type": "image/jpeg", "x-macros-install-id": "00000000-0000-4000-8000-000000000002" },
    body: new Uint8Array([0xff, 0xd8, 0xff]),
  });

  const plateResponse = await estimatePhoto();
  assert.equal(plateResponse.status, 200);
  const plateFoods = responseBody(plateResponse).foods;
  assert(Array.isArray(plateFoods));
  assert.equal(plateFoods.length, plateExpectations.length);
  plateExpectations.forEach(([name, , preparation, family, minKcal, maxKcal], index) => {
    const food = plateFoods[index]!;
    assert.equal(food.name, name);
    assert.equal(food.preparation, preparation);
    assert.equal(food.grams, 100);
    assert.notEqual(food.match, null, `${name} has no match`);
    const match = food.match!;
    assert.equal(match.source, "usdaFNDDS");
    assert.equal(Number.isInteger(match.fdcId), true);
    assert.match(match.description, family, `${name} matched ${match.description}`);
    const kcal = match.per100g.calories;
    assert.equal(kcal >= minKcal && kcal <= maxKcal, true, `${name} (${match.description}) ${kcal} kcal/100 g outside ${minKcal}-${maxKcal}`);

    for (const key of ["protein", "carbs", "fat"]) assert.equal(Number.isFinite(match.per100g[key]), true, `${name} ${key}`);
  });
  pass("meal photo attaches a USDA FNDDS generic match in the expected food family and calorie range for 14 plate foods");

  const edgeFoods = responseBody(await estimatePhoto()).foods;
  assert(Array.isArray(edgeFoods));
  assert.match(edgeFoods[0]!.match?.description ?? "", /^Lemon, raw/, "null genericName falls back to the plain name");
  assert.equal(edgeFoods[1]!.match, null, "unknown food has no match");
  assert.match(edgeFoods[2]!.match?.description ?? "", /^Lemon, raw/, "punctuation and markup do not break matching");
  assert.match(edgeFoods[3]!.match?.description ?? "", /^Tomatoes, raw/);
  assert.equal(edgeFoods[3]!.match!.per100g.calories < 30, true, "50 g cherry tomatoes stay low calorie");
  assert.equal(edgeFoods[4]!.match, null, "a long name with no food noun has no match");
  assert.match(edgeFoods[5]!.match?.description ?? "", /^Lemon, raw/, "genericName wins over the plain name");
  assert.equal(edgeFoods.every((food) => "grams" in food && "preparation" in food && "volumeMl" in food && !("genericName" in food)), true);
  pass("meal photo generic match falls back to the name, rejects unknown foods and keeps the existing response fields");

  const exhaustedBudget = await runtime("worker/usda-proxy/src/index.ts", {
    fetchMock: providers,
    bindings: {
      USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local",
      USDA_BUDGET_PER_MINUTE: "1",
    },
    durableObjects: { USDA_BUDGET: { className: "UsdaBudget", useSQLite: true } },
  });

  const acceptedQuery = "/v1/packaged-foods/search?q=QA%20cereal&provider=usda";
  const acceptedResponse = await request(exhaustedBudget.url, acceptedQuery);
  assert.equal(acceptedResponse.status, 200);
  assert.equal(acceptedResponse.headers.get("Cache-Control"), "public, s-maxage=86400");
  assert.equal(responseResults(acceptedResponse).length, 1);
  const exhaustedQuery = "/v1/packaged-foods/search?q=QA%20cereal%20second&provider=usda";
  const exhaustedResponse = await request(exhaustedBudget.url, exhaustedQuery);
  assert.equal(exhaustedResponse.status, 200);
  assert.equal(exhaustedResponse.headers.get("Cache-Control"), "no-store");
  assert.equal(exhaustedResponse.headers.get("X-MACROS-Degraded"), "usda-budget-exhausted");
  assert.equal(responseResults(exhaustedResponse).length, 0);
  const requestsBeforeRepeat = upstreamCalls;
  const repeatedExhaustedResponse = await request(exhaustedBudget.url, exhaustedQuery);
  assert.equal(repeatedExhaustedResponse.headers.get("Cache-Control"), "no-store");
  assert.equal(upstreamCalls, requestsBeforeRepeat);
  pass("USDA budget exhaustion returns no-store degraded response and does not cache it");

  const strictBudget = await runtime("worker/usda-proxy/src/index.ts", {
    fetchMock: providers,
    bindings: { USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local", USDA_BUDGET_PER_MINUTE: "14" },
    durableObjects: { USDA_BUDGET: { className: "UsdaBudget", useSQLite: true } },
  });

  let strictBudgetUpstreamCalls = upstreamCalls;

  for (let index = 1; index <= 15; index += 1) {
    const limited = await request(strictBudget.url, `/v1/usda/search?q=budget%20slot%20${index}`, {
      headers: { "cf-connecting-ip": `192.0.2.${index}` },
    });

    assert.equal(limited.status, index <= 14 ? 200 : 503);

    if (index === 15) {
      assert.equal(limited.headers.get("Cache-Control"), "no-store");
      assert.equal(limited.headers.get("X-MACROS-Degraded"), "usda-budget-exhausted");
    }
  }

  assert(upstreamCalls > strictBudgetUpstreamCalls);
  assert.equal(upstreamCalls - strictBudgetUpstreamCalls, 14);
  strictBudgetUpstreamCalls = upstreamCalls;
  assert.equal((await request(strictBudget.url, "/v1/usda/search?q=budget%20slot%2015%20retry", {
    headers: { "cf-connecting-ip": "192.0.2.100" },
  })).status, 503);
  assert.equal(upstreamCalls, strictBudgetUpstreamCalls);
  pass("SQLite Durable Object allows 14 direct USDA calls and denies the 15th without upstream traffic");

  const failOpenBudget = await runtime("tools/runtime-qa/usda-budget-failing-worker.mjs", {
    fetchMock: providers,
    bindings: { USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local" },
    ratelimits: { FOOD_SEARCH_BACKUP_LIMITER: { namespace_id: "9941", simple: { limit: 4, period: 60 } } },
  });

  const failOpenResponse = await request(failOpenBudget.url, "/v1/usda/search?q=QA%20cereal&page=7");
  assert.equal(failOpenResponse.status, 200);
  assert.equal(responseResults(failOpenResponse).length, 1);
  pass("throwing shared-budget binding fails open to USDA");

  for (let index = 1; index <= 5; index += 1) {
    const callsBefore = upstreamCalls;
    const response = await request(failOpenBudget.url, `/v2/foods/search?q=QA%20cereal${"%20cereal".repeat(index)}`);

    if (index <= 4) {
      assert.equal(response.status, 200);
      assert.equal(response.headers.get("X-MACROS-Skipped-Sources"), null);
      assert.equal(upstreamCalls - callsBefore, 2);
    } else {
      assert.equal(response.status, 503);
      assert.equal(response.headers.get("Cache-Control"), "no-store");
      assert.deepEqual(responseBody(response), { error: "Try again" });
      assert.equal(upstreamCalls, callsBefore);
    }
  }

  pass("v2 search asks the backup limiter when the shared one is slow or throws, four times per upstream, then answers 503");

  const endpointBudgets = await runtime("worker/usda-proxy/src/index.ts", {
    fetchMock: providers,
    bindings: { USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local" },
    durableObjects: { USDA_BUDGET: { className: "UsdaBudget", useSQLite: true } },
  });

  // No fixture matches the legacy queries, so a skipped OFF leaves an empty list and the route answers 503.
  const skippedOFF = async (query: string) => {
    const response = await request(endpointBudgets.url, `/v2/foods/search?q=${encodeURIComponent(query)}`);

    return response.status === 503 || (response.headers.get("X-MACROS-Skipped-Sources") ?? "").includes("openFoodFacts");
  };

  for (let index = 1; index <= 9; index += 1) assert.equal(await skippedOFF(`wingstop wings ${index}`), index === 9);
  assert.equal(await skippedOFF("QA cereal"), false);
  assert.equal(await skippedOFF("1234567890123"), false);
  pass("SQLite Durable Object keeps separate budgets: eight legacy searches leave typed search and barcode reads open");
  const detailsMock = providers.get("https://api.nal.usda.gov");
  detailsMock.intercept({ path: "/fdc/v1/food/42", method: "GET" }).reply(200, JSON.stringify({
    ...usdaFood, foodNutrients: usdaFood.foodNutrients.map(n => ({ nutrient: { id: n.nutrientId }, amount: n.value })),
  }), { headers: { "content-type": "application/json" } }).persist();
  const details = await request(usda.url, "/v1/usda/foods/42");
  assert.equal(details.status, 200); assert.equal(responseBody(details).fdcId, 42);
  assert.deepEqual(usdaRepairKey.parse(responseBody(details)), expectedUSDARepairKey);
  pass("USDA food details real route normalizes detail nutrient shape to the label serving");
  const unified = await request(usda.url, "/v2/foods/search?q=QA%20cereal");
  assert.equal(unified.status, 200);
  const unifiedUSDA = z.object({ results: z.array(z.object({ id: z.string() }).passthrough()) }).parse(unified.decoded).results.find((food) => food.id === "usda:42");
  assert.deepEqual(v2RepairKey.parse(unifiedUSDA), usdaRepairKey.parse(responseBody(details)));
  pass("v2-saved USDA food matches v1 details repair key");
  mode = "empty";
  const empty = await request(usda.url, "/v1/packaged-foods/search?q=filteredempty&page=2&provider=openFoodFacts");
  assert.equal(empty.status, 200); assert.equal(responseResults(empty).length, 0); assert.equal(responseBody(empty).hasMore, true);
  pass("filtered-empty OFF pagination preserves hasMore");

  for (const [provider, path, attempts, errorMessage] of [
    ["usda", "/v1/usda/search?q=invalidcollections&page=2&pageSize=2", 1, "USDA search is unavailable right now."],
    ["openFoodFacts", "/v1/packaged-foods/search?q=invalidcollections&provider=openFoodFacts", 2, "Open Food Facts is unavailable right now."],
  ] as const) {
    mode = "invalid-collections";
    const beforeFailure = upstreamCalls;
    const failed = await request(usda.url, path);
    assert.equal(failed.status, 503);
    assert.deepEqual(responseBody(failed), { error: errorMessage });
    assert.equal(upstreamCalls - beforeFailure, attempts);
    mode = "success";
    const beforeRecovery = upstreamCalls;
    const recovered = await request(usda.url, path);
    assert.equal(recovered.status, 200);
    assert(upstreamCalls > beforeRecovery);
    pass(`${provider} invalid collection is non-cacheable, controlled 503 and same-route recovery`);
  }

  for (const collectionMode of ["null-collections", "missing-collections"] as const) {
    mode = collectionMode;
    const usdaEmpty = await request(usda.url, `/v1/usda/search?q=${collectionMode}&page=2&pageSize=2`);
    assert.equal(usdaEmpty.status, 200);
    assert.equal(responseResults(usdaEmpty).length, 0);
    assert.equal(responseBody(usdaEmpty).hasMore, true);
    const offEmpty = await request(usda.url, `/v1/packaged-foods/search?q=${collectionMode}&provider=openFoodFacts&pageSize=2`);
    assert.equal(offEmpty.status, 200);
    assert.equal(responseResults(offEmpty).length, 0);
    assert.equal(responseBody(offEmpty).hasMore, true);
    pass(`${collectionMode} provider collections remain valid empty pages with hasMore`);
  }

  mode = "mixed-off-hits";
  const mixedHits = await request(usda.url, "/v1/packaged-foods/search?q=Mixed%20QA%20cereal&provider=openFoodFacts");
  assert.equal(mixedHits.status, 200);
  assert.equal(responseResults(mixedHits).length, 1);
  assert.equal(responseResults(mixedHits)[0].item?.code, offProduct.code);
  pass("Search-a-licious mixed malformed hits preserve valid timed-out sibling");

  mode = "success";

  for (const failure of ["401", "429", "500", "malformed"]) {
    mode = failure;
    const failed = await request(usda.url, `/v1/usda/search?q=failure${failure}`);
    assert.equal(failed.status, 503); assertNoResponseLeak(failed, /private-provider-detail/);
    mode = "success";
    const recovered = await request(usda.url, `/v1/usda/search?q=failure${failure}`);
    assert.equal(recovered.status, 200);
    pass(`USDA ${failure} generic 503 and nonsticky recovery`);
  }

  mode = "success";
  assert.equal(responseBody(await request(usda.url, "/v1/packaged-foods/barcodes/1234567890123")).product?.code, offProduct.code);
  const barcodeCalls = upstreamCalls; await request(usda.url, "/v1/packaged-foods/barcodes/1234567890123"); assert.equal(upstreamCalls, barcodeCalls);
  mode = "notfound"; assert.deepEqual(responseBody(await request(usda.url, "/v1/packaged-foods/barcodes/9999999999999")), { product: null });
  pass("barcode product, real cache and not-found null");
  mode = "notfound-404";
  const unknownCalls = upstreamCalls;
  const unknownBarcode = await request(usda.url, "/v1/packaged-foods/barcodes/4099999999991");
  assert.equal(unknownBarcode.status, 200); assert.deepEqual(responseBody(unknownBarcode), { product: null });
  assert(upstreamCalls > unknownCalls);
  const repeatedUnknownCalls = upstreamCalls;
  assert.deepEqual(responseBody(await request(usda.url, "/v1/packaged-foods/barcodes/4099999999991")), { product: null });
  assert.equal(upstreamCalls, repeatedUnknownCalls);
  const unknownSearch = await request(usda.url, "/v2/foods/search?q=4099999999991");
  assert.equal(unknownSearch.status, 200);
  assert(!(unknownSearch.headers.get("X-MACROS-Skipped-Sources") ?? "").includes("openFoodFacts"));
  pass("OFF real 404 not-found answers null, caches it, and does not degrade v2 barcode search");
  mode = "500";
  assert.equal((await request(usda.url, "/v1/packaged-foods/barcodes/8888888888888")).status, 503);
  mode = "success";
  assert.equal((await request(usda.url, "/v1/packaged-foods/barcodes/8888888888888")).status, 200);
  pass("barcode provider outage and nonsticky recovery");

  for (const failure of ["401", "429", "500", "malformed"]) {
    mode = failure;
    const failed = await request(usda.url, `/v1/packaged-foods/search?q=offfailure${failure}&provider=openFoodFacts`);
    assert.equal(failed.status, 503);
    mode = "success";
    assert.equal((await request(usda.url, `/v1/packaged-foods/search?q=offfailure${failure}&provider=openFoodFacts`)).status, 200);
    pass(`OFF ${failure} generic failure and subsequent recovery`);
  }

  // Fixture latency is bounded and abortable; timers are owned by the runtime fixture.
  let delayMode: FixturePhase = "headers";

  const phases = process.env.QA_PHASE == null
    ? ["headers", "body", "hang-headers", "hang-body"] as const
    : [fixturePhaseSchema.parse(process.env.QA_PHASE)];

  let shortDeadlineAttempts = 0;
  let shortDeadlineRecovery = false;

  const shortDeadline = await runtime("worker/usda-proxy/src/index.ts", {
    bindings: {
      USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local",
      REQUEST_DEADLINE_MS: "100", USDA_BUDGET_PER_MINUTE: "1000",
    },
    outboundService: async (req: Request) => {
      shortDeadlineAttempts++;
      const legacy = req.url.includes("/cgi/search.pl");

      const data = shortDeadlineRecovery
        ? { hits: [offProduct], products: [offProduct], count: 1, page_count: 1 }
        : { hits: [], products: [], count: 0, page_count: 1 };

      // The legacy fallback is far slower than the deadline, so only an enforced deadline can finish quickly.
      return fixtureResponse(data, "headers", legacy ? 3000 : 80);
    },
  });

  // Warm the fresh isolate first so cold start does not count against the deadline measurement.
  assert.equal((await request(shortDeadline.url, "/qa-warmup")).status, 404);
  const shortDeadlineStart = performance.now();
  const shortDeadlineResponse = await request(shortDeadline.url, "/v1/packaged-foods/search?q=QA%20cereal&provider=openFoodFacts");
  const shortDeadlineElapsed = performance.now() - shortDeadlineStart;
  assert.equal(shortDeadlineResponse.status, 200);
  assert.equal(shortDeadlineResponse.headers.get("Cache-Control"), "no-store");
  assert.equal(shortDeadlineResponse.headers.get("X-MACROS-Degraded"), "request-deadline-expired");
  assert(shortDeadlineAttempts >= 2, `expected cumulative attempts, got ${shortDeadlineAttempts}`);
  assert(shortDeadlineElapsed < 1500, `short total deadline elapsed ${shortDeadlineElapsed}ms`);
  shortDeadlineRecovery = true;
  const recoveredShortDeadline = await request(shortDeadline.url, "/v1/packaged-foods/search?q=QA%20cereal&provider=openFoodFacts");
  assert.equal(recoveredShortDeadline.status, 200);
  assert.notEqual(recoveredShortDeadline.headers.get("Cache-Control"), "no-store");
  pass("configurable deadline stops cumulative upstream attempts and allows a later same-query recovery");

  for (const phase of phases) {
    for (const path of (section === "auth-deadline" ? [] : process.env.QA_DEADLINE_PATH ? [process.env.QA_DEADLINE_PATH] : ["/v1/usda/search?q=QA%20cereal", "/v1/usda/foods/42", "/v1/packaged-foods/barcodes/1234567890123", "/v1/packaged-foods/search?q=QA%20cereal&provider=openFoodFacts"])) {
      // A fresh runtime per phase prevents recovery cache from masking the next failure.
      let upstreamAttempts = 0;

      const fresh = await runtime("worker/usda-proxy/src/index.ts", {
        bindings: {
          USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local",
          REQUEST_DEADLINE_MS: "8000",
        },
        outboundService: async (req: Request) => {
          assert(["api.nal.usda.gov", "search.openfoodfacts.org", "world.openfoodfacts.org", "world.openfoodfacts.net"].includes(new URL(req.url).hostname));
          upstreamAttempts++;
          let data: FixturePayload;

          if (req.url.includes("/product/")) {
            data = { product: offProduct };
          } else if (req.url.includes("/food/")) {
            data = { ...usdaFood, foodNutrients: usdaFood.foodNutrients.map(n => ({ nutrient: { id: n.nutrientId }, amount: n.value })) };
          } else {
            data = { foods: [usdaFood], hits: [offProduct], products: [offProduct], count: 1, page_count: 1 };
          }

          return fixtureResponse(data, delayMode);
        },
      });

      delayMode = phase;
      const start = performance.now();
      const failed = await request(fresh.url, path);
      const elapsed = performance.now() - start;
      const failedAttemptCount = upstreamAttempts;
      timingDiagnostics.push({ label: `${path.split("?")[0]} ${phase} (${failedAttemptCount} attempts)`, elapsedMs: Math.round(elapsed) });

      assert(elapsed < 8_500, `${path} ${phase} exceeded the configured 8000ms request budget`);
      assert(failedAttemptCount >= 1);
      assert.equal(failed.status, 503);

      const expectedMessage = path.includes("/v1/usda/search")
        ? "USDA search is unavailable right now."
        : path.includes("/v1/usda/foods/")
          ? "USDA food details are unavailable right now."
          : "Open Food Facts is unavailable right now.";

      assert.deepEqual(responseBody(failed), { error: expectedMessage });
      delayMode = "success";
    const recovered = await request(fresh.url, path);
    assert.equal(recovered.status, 200, JSON.stringify({ body: responseBody(recovered), headers: recovered.headers }));
      pass(`${path.split("?")[0]} ${phase} deadline and nonsticky recovery`);
    }
  }

  for (const phase of phases) {
    const authDeadline = await runtime("worker/auth/src/index.ts", { outboundService: async (req: Request) => {
      assert.equal(req.url, "https://bootstrap.qa.invalid/bootstrap");

      return fixtureResponse({ profileKey, displayName: "QA", deleted: false }, delayMode);
    }, bindings: {
      CONVEX_BOOTSTRAP_URL: "https://bootstrap.qa.invalid/bootstrap", CONVEX_BOOTSTRAP_SECRET: "qa-synthetic-only",
      JWT_PRIVATE_KEY_PKCS8: await jose.exportPKCS8(pair.privateKey), JWT_PUBLIC_JWKS: JSON.stringify({ keys: [jwk] }),
      JWT_ISSUER: "https://auth.qa.invalid", JWT_AUDIENCE: "convex", JWT_KEY_ID: "qa-key", ASTRO_REDIRECT_URL: "https://web.qa.invalid",
    } });

    delayMode = phase;
    const start = performance.now();
    const failed = await request(authDeadline.url, "/v1/token", post({ profileKey, profileSecret: raw }));
    timingDiagnostics.push({ label: `bootstrap ${phase}`, elapsedMs: Math.round(performance.now() - start) });
    assert.equal(failed.status, 500); assert.deepEqual(responseBody(failed), { error: "Request failed." });
    delayMode = "success";
    assert.equal((await request(authDeadline.url, "/v1/token", post({ profileKey, profileSecret: raw }))).status, 200);
    pass(`bootstrap ${phase} deadline and recovery`);
  }

  const photo = new Uint8Array(200 * 1024).map((_, index) => index % 251);
  photo.set([0xff, 0xd8, 0xff]);
  const imageKey = "000/000/000/0000/front_en.4";
  let imageUpstreamCalls = 0;

  const images = await runtime("worker/usda-proxy/src/index.ts", {
    bindings: { USDA_API_KEY: "qa-only", OPEN_FOOD_FACTS_USER_AGENT: "QA-local" },
    r2Buckets: ["FOOD_IMAGES"],
    outboundService: (req: Request) => {
      assert.equal(req.url, `https://images.openfoodfacts.org/images/products/${imageKey}.400.jpg`);
      imageUpstreamCalls++;

      return new Response(photo, { headers: { "content-type": "image/jpeg" } });
    },
  });

  const fetchPhoto = async () => {
    httpRequests++;
    const response = await fetch(`${images.url}/v2/foods/images/detail/${imageKey}`, { signal: AbortSignal.timeout(12000) });
    assert.equal(response.status, 200);
    assert.equal(response.headers.get("Cache-Control"), "public, max-age=31536000, immutable");

    return Buffer.from(await response.arrayBuffer());
  };

  assert((await fetchPhoto()).equals(photo), "first photo response has the full image");
  const { FOOD_IMAGES: imageBucket } = await images.mf.getBindings<{ FOOD_IMAGES: PhotoBucket }>();
  const objectKey = `off/detail/${imageKey}.jpg`;
  let storedPhoto = await imageBucket.get(objectKey);

  // The write runs in waitUntil after the response, so allow it up to 2 s to finish.
  for (let attempt = 0; storedPhoto == null && attempt < 40; attempt++) {
    await new Promise(done => setTimeout(done, 50));
    storedPhoto = await imageBucket.get(objectKey);
  }

  assert(storedPhoto != null, "photo is stored in R2 after the response");
  assert(Buffer.from(await storedPhoto.arrayBuffer()).equals(photo), "R2 holds the same bytes as the response");

  // Different bytes in R2 prove that the second answer is read from R2, not from Workers Cache.
  const replacedPhoto = photo.slice().reverse();
  await imageBucket.put(objectKey, replacedPhoto, { httpMetadata: { contentType: "image/jpeg" } });
  assert((await fetchPhoto()).equals(replacedPhoto), "second photo response comes from R2");
  assert.equal(imageUpstreamCalls, 1);
  pass("food image answers in full, stores the same bytes in R2 after the response and then serves from R2 without upstream");

  const web = await runtime("web/src/worker.ts", {
    d1Databases: { SUPPORT_DB: "qa-isolated" },
    serviceBindings: { ASSETS: () => new Response("not found", { status: 404 }) },
    crons: ["17 3 * * *"],
  });

  const db = await web.mf.getD1Database("SUPPORT_DB");

  for (const name of ["0000_create_support_requests.sql", "0001_create_waitlist_entries.sql"]) {
    const sql = await readFile(`${root}/web/migrations/${name}`, "utf8");

    for (const statement of sql.split(";").filter(value => value.trim())) await db.prepare(statement).run();
  }

  const form = (body: Record<string, string>) => ({ method: "POST", headers: { "content-type": "application/x-www-form-urlencoded" }, body: new URLSearchParams(body).toString() });
  const support = await request(web.url, "/api/support", form({ name: "QA", email: "qa@example.com", message: "Synthetic local QA message." }));
  assert.equal(support.status, 303); assert.equal(new URL(support.headers.get("location")!).origin, web.url);
  assert(support.headers.get("location")!.includes("submitted"));
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM support_requests").first<{ n: number }>())?.n, 1);
  const invalid = await request(web.url, "/api/support", form({})); assert.equal(invalid.status, 303); assert(invalid.headers.get("location")!.includes("invalid"));
  pass("real support form insert and fixed same-origin success/invalid redirects");

  const supportHoneypot = await request(web.url, "/api/support", form({
    name: "Bot",
    email: "bot@example.com",
    message: "Synthetic honeypot submission.",
    website: "filled",
  }));

  assert.equal(supportHoneypot.status, 303);
  assert(supportHoneypot.headers.get("location")!.includes("submitted"));
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM support_requests").first<{ n: number }>())?.n, 1);
  pass("support honeypot returns success without inserting a row");
  assert.equal((await request(web.url, "/api/waitlist", form({ email: " QA@EXAMPLE.COM " }))).status, 200);
  assert.equal((await request(web.url, "/api/waitlist", form({ email: "qa@example.com" }))).status, 200);
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM waitlist_entries").first<{ n: number }>())?.n, 1);
  assert.equal((await request(web.url, "/api/waitlist", form({ email: "bot@example.com", website: "filled" }))).status, 200);
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM waitlist_entries").first<{ n: number }>())?.n, 1);
  pass("waitlist honeypot returns success without inserting a row");
  assert.equal((await request(web.url, "/api/waitlist", { method: "POST", headers: { "content-type": "application/json" }, body: "{" })).status, 400);
  pass("real waitlist form normalization/duplicate and malformed JSON");

  await db.prepare("INSERT INTO support_requests (name, email, message, created_at) VALUES (?, ?, ?, datetime('now', '-366 days'))")
    .bind("Old QA", "old-qa@example.com", "Synthetic expired message.").run();
  await db.prepare("INSERT INTO waitlist_entries (email, created_at) VALUES (?, datetime('now', '-366 days'))")
    .bind("old-qa@example.com").run();
  await db.prepare("INSERT INTO waitlist_entries (email, created_at) VALUES (?, datetime('now'))")
    .bind("new-qa@example.com").run();
  const scheduledWorker = await web.mf.getWorker();

  // SAFETY: Miniflare exposes scheduled() on its Worker binding when cron triggers are configured.
  const scheduledDispatch = scheduledWorker as typeof scheduledWorker & {
    scheduled(options: { cron: string; scheduledTime: number }): Promise<void>;
  };

  await scheduledDispatch.scheduled({ cron: "17 3 * * *", scheduledTime: Date.now() });
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM support_requests WHERE email = ?").bind("old-qa@example.com").first<{ n: number }>())?.n, 0);
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM support_requests").first<{ n: number }>())?.n, 1);
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM waitlist_entries WHERE email = ?").bind("old-qa@example.com").first<{ n: number }>())?.n, 0);
  assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM waitlist_entries WHERE email = ?").bind("new-qa@example.com").first<{ n: number }>())?.n, 1);
  pass("Miniflare scheduled event purges old D1 rows and retains recent submissions");

  const broken = await runtime("web/src/worker.ts", { d1Databases: { SUPPORT_DB: "qa-isolated-broken" }, serviceBindings: { ASSETS: () => new Response("not found", { status: 404 }) } });

  for (const path of ["/api/support", "/api/waitlist"]) {
    const failed = await request(broken.url, path, post({ name: "QA", email: "qa@example.com", message: "Synthetic local QA message." }));
    assert.equal(failed.status, 500); assertNoResponseLeak(failed, /no such table: support_requests/);
    pass(`real D1 missing-table ${path} controlled 500`);
  }

  const dbForm = await request(broken.url, "/api/support", form({ name: "QA", email: "qa@example.com", message: "Synthetic local QA message." }));
  assert.equal(dbForm.status, 303); assert(dbForm.headers.get("location")!.includes("error"));
  pass("D1 failure support form fixed error redirect");
} catch (error) {
  // Assertion messages cannot include token/key fixture values.
  findings.push(error instanceof Error ? `${error.name}: ${error.message.replace(/eyJ[A-Za-z0-9_.-]+/g, "[redacted]")}` : "Harness failure");
  process.exitCode = 1;
} finally {
  for (const timer of fixtureTimers) clearTimeout(timer);

  for (const close of fixtureClosers) close();

  const cleanup = await Promise.allSettled([
    ...servers.map(server => server.stop()),
    ...runtimes.map(mf => mf.dispose()),
    ...mocks.map(mock => mock.close()),
  ]);

  const cleanupFailures = cleanup.filter(result => result.status === "rejected").length;

  if (cleanupFailures > 0) { process.exitCode = 1; findings.push(`${cleanupFailures} resource cleanup failures.`); }

  const report = { result: process.exitCode ? "FAIL" : "PASS", httpRequests, assertionGroups: checks.length, checks, findings, timingDiagnostics, cleanup: cleanupFailures ? "FAILED" : "all loopback servers, Miniflare instances, mocks and fixtures disposed" };
  await writeFile(`${outputDir}/runtime-e2e.json`, JSON.stringify(report, null, 2));
  await writeFile(`${outputDir}/runtime-e2e.log`, JSON.stringify(report, null, 2) + "\n");
  console.log(JSON.stringify(report, null, 2));
}
