import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readdirSync, statSync } from "node:fs";
import { join } from "node:path";

const executable = process.argv[2];
if (!executable) {
  console.error("usage: node test/api-since.mjs <pudu-executable>");
  process.exit(2);
}

const library = "packages/pudu/v0.1/lib";
const files = [];
const walk = directory => {
  for (const name of readdirSync(directory)) {
    const path = join(directory, name);
    if (statSync(path).isDirectory()) walk(path);
    else if (path.endsWith(".pudu")) files.push(path);
  }
};
walk(join(library, "Std"));
walk(join(library, "Ark"));

const index = JSON.parse(
  execFileSync(executable, ["api", "--json", ...files], { stdio: "pipe", maxBuffer: 64 * 1024 * 1024 }).toString()
);
const undated = index.exports.filter(entry => entry.kind !== "derive" && !entry.since);
assert.deepEqual(undated.map(entry => `${entry.module}.${entry.name}`), [], "every Std and Ark export carries since");
console.log(JSON.stringify({ exports: index.exports.length, undated: undated.length }));
