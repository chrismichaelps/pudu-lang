import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";

const executable = process.argv[2];
if (!executable) {
  console.error("usage: node test/api-check.mjs <pudu-executable>");
  process.exit(2);
}

const result = spawnSync(
  executable,
  ["api", "check", "--baseline", "test-fixtures/lifecycle/compat/baseline.json", "test-fixtures/lifecycle/compat/Shapes.pudu"],
  { encoding: "utf8" }
);
assert.equal(result.status, 1, `a breaking verdict fails: ${result.stderr}`);
assert.deepEqual(result.stdout.trim().split("\n"), [
  "breaking\tShapes.area\tsignature changed",
  "minor\tShapes.circle\tstabilized",
  "breaking\tShapes.diagonal\tremoved",
  "minor\tShapes.perimeter\tdeprecated",
  "minor\tShapes.volume\tadded",
  "verdict\tbreaking",
]);
console.log(JSON.stringify({ verdict: "breaking", findings: 5 }));
