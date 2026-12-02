import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";

const executable = process.argv[2];
if (!executable) {
  console.error("usage: node test/api-lifecycle.mjs <pudu-executable>");
  process.exit(2);
}

const index = JSON.parse(
  execFileSync(executable, ["api", "--json", "test-fixtures/lifecycle/Inherited.pudu"], { stdio: "pipe" }).toString()
);
const byName = new Map(index.exports.map(entry => [entry.name, entry]));

assert.equal(index.schema, 2);
assert.equal(typeof index.version, "string");
for (const entry of index.exports) {
  assert.equal(entry.module, "Inherited");
  assert.ok(entry.shape, `${entry.name} carries its documentation shape`);
  assert.deepEqual(entry.stability, { state: "unstable", feature: "shapes" });
}
assert.equal(byName.get("SIDES").since, "0.1.1");
assert.equal(byName.get("main").since, "0.1.0");
assert.deepEqual(byName.get("surface").deprecated, {
  since: "0.1.4",
  note: "area is width times height",
  useInstead: "Inherited.area",
});
assert.equal(byName.get("area").deprecated, undefined);
const height = byName.get("Box").members.find(member => member.name === "height");
assert.equal(height.since, "0.1.4");
const dim = byName.get("Tone").members.find(member => member.name === "Dim");
assert.equal(dim.deprecated.since, "0.1.3");

console.log(JSON.stringify({ schema: index.schema, exports: index.exports.length }));
