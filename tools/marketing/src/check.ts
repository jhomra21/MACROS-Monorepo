import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { decodePosts } from "./score";

const root = fileURLToPath(new URL("../../../", import.meta.url));

const fixture = fileURLToPath(new URL("../fixtures/studio-sample.tsv", import.meta.url));

const sourceCsv = join(root, "docs", "marketing", "tiktok", "posts.csv");

const workingDirectory = fileURLToPath(new URL("..", import.meta.url));

const temporaryDirectory = await mkdtemp(join(tmpdir(), "marketing-score-"));

const temporaryCsv = join(temporaryDirectory, "posts.csv");

const copiedData = await readFile(sourceCsv);

await writeFile(temporaryCsv, copiedData);

try {
  const command = [
    "run", "score", "--", fixture, "--posts", temporaryCsv,
    "--now", "2027-01-04T18:00:00-06:00",
  ];

  const first = Bun.spawnSync([process.execPath, ...command], { cwd: workingDirectory });

  if (first.exitCode !== 0) throw new Error(new TextDecoder().decode(first.stderr));
  const firstContent = await readFile(temporaryCsv, "utf8");
  const scoredPosts = decodePosts(firstContent);
  const januaryRow = scoredPosts.find((post) => post.caption_prefix === "January post with compact metric");
  const decemberRows = scoredPosts.filter((post) => post.caption_prefix === "December post with a day boundary");
  const narrowSpaceRow = scoredPosts.find((post) => post.caption_prefix === "Narrow no-break space date");

  if (januaryRow?.views_24h !== "1200") throw new Error("The 1.2K metric did not parse to 1200 at 24 hours");

  if (decemberRows.length !== 1 || decemberRows[0]?.views_72h !== "245") {
    throw new Error("Duplicate Dec-to-Jan fixture row was not deduplicated and snapshotted");
  }

  if (narrowSpaceRow?.views_72h !== "52") throw new Error("The narrow no-break-space date did not parse");
  const second = Bun.spawnSync([process.execPath, ...command], { cwd: workingDirectory });

  if (second.exitCode !== 0) throw new Error(new TextDecoder().decode(second.stderr));
  const secondContent = await readFile(temporaryCsv, "utf8");

  if (firstContent !== secondContent) throw new Error("Score output changed on the second run");
  console.log(new TextDecoder().decode(first.stdout).trim());
  console.log("Idempotence check passed; duplicate fixture row was deduplicated.");
} finally {
  await rm(temporaryDirectory, { recursive: true, force: true });
}
