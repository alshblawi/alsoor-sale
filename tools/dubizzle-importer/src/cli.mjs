import { mkdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { dryRun } from "./dry-run.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

function lines(report) {
  const rows = [
    "# Dubizzle Kuwait dry run",
    "",
    "This preview was not written to Supabase and no listing was published.",
    "",
    `Requested: ${report.requested}`,
    `Eligible: ${report.summary.eligible}`,
    `Rejected: ${report.summary.rejected}`,
    `Duplicates skipped: ${report.summary.duplicates}`,
    `Pages fetched: ${report.pagesFetched}`,
  ];
  if (report.blocked) {
    rows.push("", `Stopped: ${report.blocked.detail}`);
  }
  if (report.eligible.length) {
    rows.push("", "## Eligible drafts");
    for (const listing of report.eligible) {
      rows.push(`- ${listing.title} (${listing.source.id}) → ${listing.category_slug}`);
    }
  }
  const reasons = {};
  for (const item of report.rejected) reasons[item.reason] = (reasons[item.reason] ?? 0) + 1;
  if (Object.keys(reasons).length) {
    rows.push("", "## Rejected");
    for (const [reason, count] of Object.entries(reasons)) rows.push(`- ${reason}: ${count}`);
  }
  rows.push("");
  return rows.join("\n");
}

const limit = Number(process.argv.find((arg) => arg.startsWith("--limit="))?.slice(8) ?? 10);
const authorization = JSON.parse(await readFile(path.join(root, "config/authorization.json"), "utf8"));
const output = path.join(root, "output");
await mkdir(output, { recursive: true });
const logPath = path.join(output, "import.log");
const log = async (event) => {
  await writeFile(logPath, `${JSON.stringify({ at: new Date().toISOString(), ...event })}\n`, { flag: "a" });
};
const report = await dryRun({
  limit,
  authorization,
  imageDirectory: path.join(output, "staging"),
  log,
});
await writeFile(path.join(output, "dry-run-report.json"), `${JSON.stringify(report, null, 2)}\n`);
await writeFile(path.join(output, "dry-run-report.md"), lines(report));
console.log(lines(report));
