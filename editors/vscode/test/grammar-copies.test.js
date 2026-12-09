const test = require("node:test");
const assert = require("node:assert");
const { spawnSync } = require("child_process");
const path = require("path");

test("the Sublime Text grammar matches the VS Code grammar", () => {
  const script = path.join(__dirname, "..", "..", "sublime", "generate.js");
  const run = spawnSync(process.execPath, [script, "--check"], { encoding: "utf8" });
  assert.equal(run.status, 0, run.stderr);
});
