import { readFile, writeFile } from "node:fs/promises";

export const OWNER_BAR_VIEWS = 1000;

export const OWNER_STRETCH_VIEWS = 10000;

export type Post = {
  created: string;
  kind: string;
  format: string;
  hook: string;
  caption_prefix: string;
  views_24h: string;
  views_72h: string;
  likes_72h: string;
  comments_72h: string;
  first_seen: string;
};

type StudioRow = {
  created: string;
  kind: string;
  views: number | null;
  likes: number | null;
  comments: number | null;
  caption: string;
  time: number;
};

type ScoreOptions = {
  input: string;
  csvPath: string | URL;
  now: Date;
  offset: number;
};

const columns: (keyof Post)[] = [
  "created", "kind", "format", "hook", "caption_prefix", "views_24h",
  "views_72h", "likes_72h", "comments_72h", "first_seen",
];

function parseCsv(text: string): string[][] {
  const rows: string[][] = [];
  let row: string[] = [];
  let field = "";
  let quoted = false;

  for (let index = 0; index < text.length; index += 1) {
    const char = text[index] ?? "";

    if (quoted && char === '"') {
      if (text[index + 1] === '"') {
        field += '"';
        index += 1;
      } else {
        quoted = false;
      }
    } else if (char === '"' && field.length === 0) {
      quoted = true;
    } else if (!quoted && char === ",") {
      row.push(field);
      field = "";
    } else if (!quoted && (char === "\n" || char === "\r")) {
      if (char === "\r" && text[index + 1] === "\n") index += 1;
      row.push(field);

      if (row.some((value) => value.length > 0)) rows.push(row);
      row = [];
      field = "";
    } else {
      field += char;
    }
  }

  if (field.length > 0 || row.length > 0) {
    row.push(field);
    rows.push(row);
  }

  return rows;
}

function encodeCsvField(value: string): string {
  return /[",\r\n]/.test(value) ? `"${value.replaceAll('"', '""')}"` : value;
}

export function encodePosts(posts: Post[]): string {
  const lines = [columns.join(",")];

  for (const post of posts) {
    lines.push(columns.map((column) => encodeCsvField(post[column])).join(","));
  }

  return `${lines.join("\n")}\n`;
}

export function decodePosts(text: string): Post[] {
  const rows = parseCsv(text);
  const header = rows.shift() ?? [];

  return rows.map((values) => {
    const post: Post = {
      created: "",
      kind: "",
      format: "",
      hook: "",
      caption_prefix: "",
      views_24h: "",
      views_72h: "",
      likes_72h: "",
      comments_72h: "",
      first_seen: "",
    };

    for (const column of columns) {
      const position = header.indexOf(column);
      post[column] = values[position] ?? "";
    }

    return post;
  });
}

function metric(value: string): number | null {
  const normalized = value.replaceAll(",", "").trim().toUpperCase();
  const match = /^(\d+(?:\.\d+)?)\s*([KM])?$/.exec(normalized);

  if (!match) return null;
  const amount = Number(match[1]);
  const multiplier = match[2] === "M" ? 1_000_000 : match[2] === "K" ? 1_000 : 1;

  return Math.round(amount * multiplier);
}

function parseCreated(value: string, now: Date, offset: number): number | null {
  const normalized = value.replaceAll("\u202f", " ").trim();
  const match = /^([A-Z][a-z]{2}) (\d{1,2}), (\d{1,2}):(\d{2}) ([AP]M)$/.exec(normalized);

  if (!match) return null;
  const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
  const month = months.indexOf(match[1] ?? "");

  if (month < 0) return null;
  const hour12 = Number(match[3]);
  const minute = Number(match[4]);

  if (hour12 < 1 || hour12 > 12 || minute > 59) return null;
  let year = now.getUTCFullYear();
  let hour = hour12 % 12;

  if (match[5] === "PM") hour += 12;
  const date = new Date(Date.UTC(year, month, Number(match[2]), hour, minute) - offset * 60_000);

  if (date.getTime() > now.getTime()) {
    year -= 1;
  }

  return Date.UTC(year, month, Number(match[2]), hour, minute);
}

function offsetMinutes(iso: string): number {
  const match = /([+-])(\d{2}):(\d{2})$/.exec(iso);

  if (!match) return 0;
  const direction = match[1] === "-" ? -1 : 1;

  return direction * (Number(match[2]) * 60 + Number(match[3]));
}

function createdTimestamp(value: string, now: Date, offset: number): number | null {
  const utc = parseCreated(value, now, offset);

  return utc === null ? null : utc - offset * 60_000;
}

export function parseStudioTsv(text: string, now: Date, offset: number): StudioRow[] {
  const unique = new Map<string, StudioRow>();

  for (const line of text.split(/\r?\n/)) {
    if (!line.trim()) continue;
    const fields = line.split("\t");

    if (fields[0]?.toLowerCase() === "created") continue;

    if (fields.length < 6) continue;
    const created = (fields[0] ?? "").replaceAll("\u202f", " ").trim();
    const kind = (fields[1] ?? "").trim().toLowerCase();
    const caption = (fields.slice(5).join("\t")).replace(/[\t\r\n]/g, " ").trim();
    const time = createdTimestamp(created, now, offset);

    if (time === null || (kind !== "video" && kind !== "photo") || caption.length === 0) continue;

    const row: StudioRow = {
      created, kind,
      views: metric(fields[2] ?? ""),
      likes: metric(fields[3] ?? ""),
      comments: metric(fields[4] ?? ""),
      caption: caption.slice(0, 120),
      time,
    };

    const key = `${created}\u0000${row.caption}`;
    const previous = unique.get(key);

    if (!previous || row.views !== null) unique.set(key, row);
  }

  return [...unique.values()];
}

function matches(post: Post, row: StudioRow): boolean {
  return post.created.replaceAll("\u202f", " ") === row.created
    && (row.caption.startsWith(post.caption_prefix) || post.caption_prefix.startsWith(row.caption));
}

function dateOnly(timestamp: number): string {
  return new Date(timestamp).toISOString().slice(0, 10);
}

export function mergeRows(posts: Post[], rows: StudioRow[], now: Date, offset: number): Post[] {
  const result = posts.map((post) => ({ ...post }));

  for (const row of rows) {
    let post = result.find((candidate) => matches(candidate, row));

    if (!post) {
      post = {
        created: row.created, kind: row.kind, format: "unknown", hook: "",
        caption_prefix: row.caption, views_24h: "", views_72h: "",
        likes_72h: "", comments_72h: "", first_seen: dateOnly(now.getTime()),
      };
      result.push(post);
    }

    post.kind = row.kind;
    const age = now.getTime() - row.time;

    if (age >= 24 * 60 * 60 * 1000 && post.views_24h === "" && row.views !== null) {
      post.views_24h = String(row.views);
    }

    if (age >= 72 * 60 * 60 * 1000) {
      if (post.views_72h === "" && row.views !== null) post.views_72h = String(row.views);

      if (post.likes_72h === "" && row.likes !== null) post.likes_72h = String(row.likes);

      if (post.comments_72h === "" && row.comments !== null) post.comments_72h = String(row.comments);
    }
  }

  return result.sort((left, right) => {
    const leftTime = createdTimestamp(left.created, now, offset) ?? 0;
    const rightTime = createdTimestamp(right.created, now, offset) ?? 0;

    return leftTime - rightTime || left.created.localeCompare(right.created);
  });
}

function median(values: number[]): number | null {
  if (values.length === 0) return null;
  const sorted = [...values].sort((left, right) => left - right);
  const middle = Math.floor(sorted.length / 2);

  if (sorted.length % 2 === 1) return sorted[middle] ?? null;

  return ((sorted[middle - 1] ?? 0) + (sorted[middle] ?? 0)) / 2;
}

function ownerBarLine(posts: Post[]): string {
  const measured: { post: Post; views: number }[] = [];

  for (const post of posts) {
    const views = Number(post.views_72h);

    if (post.views_72h !== "" && Number.isFinite(views)) measured.push({ post, views });
  }

  const ownerCount = measured.filter(({ views }) => views >= OWNER_BAR_VIEWS).length;

  const stretchCount = measured.filter(({ views }) => views >= OWNER_STRETCH_VIEWS).length;

  const best = measured.reduce<{ post: Post; views: number } | null>(
    (current, item) => current === null || item.views > current.views ? item : current,
    null,
  );

  return `Owner bar (72h views): 1K+ ${ownerCount} of ${measured.length} posts, 10K+ ${stretchCount}; best ${best?.views ?? "n/a"} | ${best?.post.caption_prefix ?? ""}`;
}

export function scoreSummary(posts: Post[], now: Date, offset: number): string {
  const recent = [...posts]
    .filter((post) => post.views_72h !== "")
    .sort((left, right) => (createdTimestamp(right.created, now, offset) ?? 0) - (createdTimestamp(left.created, now, offset) ?? 0))
    .slice(0, 21);

  const accountMedian = median(recent.map((post) => Number(post.views_72h)).filter(Number.isFinite));
  const groups = new Map<string, Post[]>();

  for (const post of posts) {
    const group = groups.get(post.format) ?? [];
    group.push(post);
    groups.set(post.format, group);
  }

  const lines = [
    `Account median (last 21 with 72h views): ${accountMedian ?? "n/a"}`,
    ownerBarLine(posts),
  ];

  for (const [format, group] of [...groups.entries()].sort(([left], [right]) => left.localeCompare(right))) {
    const values = group
      .filter((post) => post.views_72h !== "")
      .map((post) => Number(post.views_72h))
      .filter(Number.isFinite);

    const formatMedian = median(values);
    const multiple = accountMedian !== null && formatMedian !== null ? formatMedian / accountMedian : null;
    let status = "test";

    if (group.length >= 10 && multiple !== null) {
      status = multiple >= 1.5 ? "double" : multiple < 0.6 ? "retire" : "keep";
    }

    lines.push(`${format}: count ${group.length}, median views_72h ${formatMedian ?? "n/a"}, multiple ${multiple?.toFixed(2) ?? "n/a"}x, status ${status}`);
  }

  if (accountMedian !== null) {
    for (const post of posts) {
      if (Number(post.views_72h) >= accountMedian * 1.5) {
        const belowOwnerBar = Number(post.views_72h) < OWNER_BAR_VIEWS;
        lines.push(`winner: ${post.created} | ${post.caption_prefix}${belowOwnerBar ? " (below owner bar)" : ""}`);
      }
    }
  }

  lines.push(...styleLines(posts, now, offset), ...trendLines(posts, now, offset));

  return lines.join("\n");
}

// Owner switched every post to the carousel style in style.md on this date.
const NEW_STYLE_START = Date.UTC(2026, 11, 15);

const DAY_MS = 24 * 60 * 60 * 1000;

function measuredViews(posts: Post[], column: "views_24h" | "views_72h"): number[] {
  return posts.flatMap((post) => {
    const views = Number(post[column]);

    return post[column] !== "" && Number.isFinite(views) ? [views] : [];
  });
}

function styleLines(posts: Post[], now: Date, offset: number): string[] {
  const isNew = (post: Post): boolean => (parseCreated(post.created, now, offset) ?? 0) >= NEW_STYLE_START;
  const newViews = measuredViews(posts.filter(isNew), "views_72h");
  const oldViews = measuredViews(posts.filter((post) => !isNew(post)), "views_72h");
  const cleared = newViews.filter((views) => views >= OWNER_BAR_VIEWS).length;

  return [`New style (since 2026-12-15): 1K+ at 72h ${cleared} of ${newViews.length}, median ${median(newViews) ?? "n/a"} vs old style median ${median(oldViews) ?? "n/a"} (${oldViews.length} posts)`];
}

// Trend watch uses 24 h views so a post counts a day after it goes up instead of three.
function trendLines(posts: Post[], now: Date, offset: number): string[] {
  const ageOf = (post: Post): number => now.getTime() - (createdTimestamp(post.created, now, offset) ?? 0);
  const within = (days: number) => (post: Post): boolean => ageOf(post) <= days * DAY_MS;
  const week = posts.filter(within(7));
  const month = posts.filter(within(30));
  const weekMedian = median(measuredViews(week, "views_24h"));
  const monthMedian = median(measuredViews(month, "views_24h"));
  const ratio = (recent: number | null, base: number | null): string => recent !== null && base ? (recent / base).toFixed(2) : "n/a";
  const lines = [`Trend (24h views): account 7d median ${weekMedian ?? "n/a"} vs 30d ${monthMedian ?? "n/a"}, ${ratio(weekMedian, monthMedian)}x`];
  const formats = [...new Set(month.map((post) => post.format))].sort();

  for (const format of formats) {
    const weekValues = measuredViews(week.filter((post) => post.format === format), "views_24h");
    const monthValues = measuredViews(month.filter((post) => post.format === format), "views_24h");
    const change = ratio(median(weekValues), median(monthValues));
    const label = change === "n/a" ? "no 7d data" : Number(change) >= 1.5 ? "rising" : Number(change) < 0.5 ? "falling" : "steady";

    lines.push(`trend ${format}: 7d median ${median(weekValues) ?? "n/a"} (${weekValues.length}) vs 30d ${median(monthValues) ?? "n/a"} (${monthValues.length}), ${change}x, ${label}`);
  }

  for (const post of posts.filter(within(2))) {
    if (weekMedian !== null && Number(post.views_24h) >= weekMedian * 2) {
      lines.push(`rising post: ${post.created} | ${post.caption_prefix}`);
    }
  }

  return lines;
}

function parseArgs(args: string[]): ScoreOptions {
  const input = args.find((arg, index) => !arg.startsWith("--") && args[index - 1] !== "--now" && args[index - 1] !== "--posts");

  if (!input) throw new Error("Usage: bun run score -- <studio.tsv> [--now 2026-12-04T18:00:00-06:00]");
  const postsIndex = args.indexOf("--posts");

  const csvPath = postsIndex >= 0
    ? args[postsIndex + 1]
    : new URL("../../../docs/marketing/tiktok/posts.csv", import.meta.url);

  if (!csvPath) throw new Error("--posts requires a CSV path");
  const nowIndex = args.indexOf("--now");
  const nowText = nowIndex >= 0 ? args[nowIndex + 1] : new Date().toISOString();

  if (!nowText) throw new Error("--now requires an ISO timestamp");
  const now = new Date(nowText);

  if (!Number.isFinite(now.getTime())) throw new Error(`Invalid --now timestamp: ${nowText}`);

  const offset = nowIndex >= 0 ? offsetMinutes(nowText) : -now.getTimezoneOffset();

  return { input, csvPath, now, offset };
}

async function main(): Promise<void> {
  const { input, csvPath, now, offset } = parseArgs(Bun.argv.slice(2));
  const studio = parseStudioTsv(await readFile(input, "utf8"), now, offset);
  const posts = mergeRows(decodePosts(await readFile(csvPath, "utf8")), studio, now, offset);
  await writeFile(csvPath, encodePosts(posts));
  console.log(scoreSummary(posts, now, offset));
}

if (import.meta.main) await main();
