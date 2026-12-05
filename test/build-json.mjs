// `pudu build --json` is a machine contract, not a decoration.
//
// Every build artifact must answer one JSON document on standard output, with
// the live progress suppressed and diagnostics on standard error. The failure
// this exists to stop is a flag that is accepted and then ignored: a CI job
// parses standard output, gets a human sentence, and reports the wrong thing.
// A build refused before it began answers too: an empty stream where the
// document belongs is a parse error standing where an outcome should be.
// Native builds must not append their usual closing line either.
//
// Usage: node test/build-json.mjs <path-to-pudu>

import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import process from "node:process";

const executable = process.argv[2] ?? "pudu";
const directory = mkdtempSync(join(tmpdir(), "pudu-build-json-"));
const failures = [];

const program = `module JsonBuild

import Std.Io as Io

fn main() -> Int {
  match Io.writeLine("json-build") {
    case Ok(_) => 0
    case Err(_) => 1
  }
}
`;

const source = join(directory, "JsonBuild.pudu");
writeFileSync(source, program);

const run = (args) =>
  spawnSync(executable, args, { cwd: directory, encoding: "utf8", maxBuffer: 16 * 1024 * 1024 });

const document = (label, result) => {
  if (result.status !== 0) {
    failures.push(`${label} exited ${result.status}: ${(result.stderr || result.stdout).trim().slice(0, 300)}`);
    return null;
  }
  try {
    return JSON.parse(result.stdout);
  } catch (problem) {
    failures.push(`${label} did not write one JSON document: ${problem.message}; got ${JSON.stringify(result.stdout.slice(0, 300))}`);
    return null;
  }
};

const stageNames = (built) => (built?.stages ?? []).map((stage) => stage.name);

const runs = (path) => spawnSync(path, [], { cwd: directory, encoding: "utf8", env: {} });

// A bundle is the default artifact. It must honor --json even though it is not
// a native build, and its stages must describe what actually happened.
const bundle = join(directory, "json-bundle");
const bundleResult = run(["build", source, "--json", "-o", bundle]);
const bundleJson = document("bundle build", bundleResult);
if (bundleJson) {
  if (bundleJson.status !== "ok") failures.push(`bundle build status was ${JSON.stringify(bundleJson.status)}`);
  if (bundleJson.target !== bundle) failures.push(`bundle build target was ${JSON.stringify(bundleJson.target)}`);
  if (!/^[1-9][0-9]*$/.test(String(bundleJson.modules))) failures.push(`bundle build modules was ${JSON.stringify(bundleJson.modules)}`);
  const names = stageNames(bundleJson);
  if (!names.includes("Parse & typecheck") || !names.includes("Write bundle")) {
    failures.push(`bundle build stages were ${JSON.stringify(names)}`);
  }
}
if (!existsSync(bundle)) failures.push("bundle build wrote no artifact");
else if (runs(bundle).stdout.trim() !== "json-build") failures.push("the JSON-built bundle did not run");

// The native path already had --json, but appended its closing sentence to the
// document. One document means the closing line is gone.
const native = join(directory, "json-native");
const nativeResult = run(["build", source, "--native", "--json", "-o", native]);
const nativeJson = document("native build", nativeResult);
if (nativeJson) {
  if (nativeJson.status !== "ok") failures.push(`native build status was ${JSON.stringify(nativeJson.status)}`);
  if (!stageNames(nativeJson).includes("Compile native executable")) failures.push(`native build stages were ${JSON.stringify(stageNames(nativeJson))}`);
}
if (!existsSync(native)) failures.push("native build wrote no artifact");
else if (runs(native).stdout.trim() !== "json-build") failures.push("the JSON-built native program did not run");

// A bundle can be attached to a runtime. The JSON contract does not depend on
// which artifact form was asked for.
const attached = join(directory, "json-attached");
const attachedResult = run(["build", source, "--json", "--runtime", bundle, "-o", attached]);
const attachedJson = document("runtime-attached build", attachedResult);
if (attachedJson && attachedJson.status !== "ok") failures.push(`runtime-attached build status was ${JSON.stringify(attachedJson.status)}`);
if (!existsSync(attached)) failures.push("runtime-attached build wrote no artifact");
else if (runs(attached).stdout.trim() !== "json-build") failures.push("the JSON-built runtime-attached program did not run");

// The human path keeps its historical one-line artifact summary.
const human = join(directory, "json-human");
const humanResult = run(["build", source, "-o", human]);
if (humanResult.status !== 0) failures.push(`human build exited ${humanResult.status}: ${humanResult.stderr.trim().slice(0, 300)}`);
else if (!/\(\d+ modules\)/.test(humanResult.stdout)) failures.push(`human build output was ${JSON.stringify(humanResult.stdout)}`);

// A failed build is still one document. The diagnostics stay on standard
// error, and the failed stage is visible in the stages that were reached.
const broken = join(directory, "Broken.pudu");
writeFileSync(broken, "module Broken\n\nfn main() -> Int {\n  \"not an int\"\n}\n");
const brokenOutput = join(directory, "json-broken");
const brokenResult = run(["build", broken, "--json", "-o", brokenOutput]);
if (brokenResult.status === 0) failures.push("a build with a type error succeeded");
const brokenJson = (() => {
  try {
    return JSON.parse(brokenResult.stdout);
  } catch (problem) {
    failures.push(`failed build did not write one JSON document: ${problem.message}; got ${JSON.stringify(brokenResult.stdout.slice(0, 300))}`);
    return null;
  }
})();
if (brokenJson) {
  if (brokenJson.status !== "error") failures.push(`failed build status was ${JSON.stringify(brokenJson.status)}`);
  if (!Array.isArray(brokenJson.stages) || !brokenJson.stages.some((stage) => stage.ok === false)) {
    failures.push(`failed build stages were ${JSON.stringify(brokenJson.stages)}`);
  }
}
if (!brokenResult.stderr.trim()) failures.push("failed build wrote no diagnostic to standard error");
if (existsSync(brokenOutput)) failures.push("failed build left an artifact behind");

// The native failure path shares the document, so a broken program does not
// put human diagnostics on standard output before the pipeline stops.
const brokenNativeOutput = join(directory, "json-broken-native");
const brokenNativeResult = run(["build", broken, "--native", "--json", "-o", brokenNativeOutput]);
if (brokenNativeResult.status === 0) failures.push("a native build with a type error succeeded");
const brokenNativeJson = (() => {
  try {
    return JSON.parse(brokenNativeResult.stdout);
  } catch (problem) {
    failures.push(`failed native build did not write one JSON document: ${problem.message}; got ${JSON.stringify(brokenNativeResult.stdout.slice(0, 300))}`);
    return null;
  }
})();
if (brokenNativeJson && brokenNativeJson.status !== "error") {
  failures.push(`failed native build status was ${JSON.stringify(brokenNativeJson.status)}`);
}
if (!brokenNativeResult.stderr.trim()) failures.push("failed native build wrote no diagnostic to standard error");
if (existsSync(brokenNativeOutput)) failures.push("failed native build left an artifact behind");

// A build refused before it began still owes the caller one document. The
// flag was accepted, so standard output is being read for a JSON parse: an
// empty stream there is a parse error standing where an outcome should be.
const refusals = [
  { label: "native with runtime", args: ["build", source, "--json", "--native", "--runtime", bundle] },
  { label: "unknown native target", args: ["build", source, "--json", "--native", "--target", "no-such-target"] },
  { label: "app without native", args: ["build", source, "--json", "--app"] },
  { label: "unknown host target", args: ["build", source, "--json", "--target", "no-such-host"] },
  { label: "runtime and target together", args: ["build", source, "--json", "--runtime", bundle, "--target", "linux-musl-x86_64"] },
  { label: "unknown iOS option", args: ["ios", "build", source, "--json", "--no-such-option"] },
  { label: "unknown Android option", args: ["android", "build", source, "--json", "--no-such-option"] },
];
for (const refusal of refusals) {
  const result = run(refusal.args);
  if (result.status === 0) failures.push(`${refusal.label} succeeded`);
  let parsed = null;
  try {
    parsed = JSON.parse(result.stdout);
  } catch (problem) {
    failures.push(`${refusal.label} did not write one JSON document: ${problem.message}; got ${JSON.stringify(result.stdout.slice(0, 300))}`);
  }
  if (parsed) {
    if (parsed.status !== "error") failures.push(`${refusal.label} status was ${JSON.stringify(parsed.status)}`);
    if (!parsed.summary) failures.push(`${refusal.label} named no reason`);
    if (!Array.isArray(parsed.stages) || parsed.stages.length !== 0) {
      failures.push(`${refusal.label} stages were ${JSON.stringify(parsed.stages)}`);
    }
  }
  if (!result.stderr.trim()) failures.push(`${refusal.label} wrote no reason to standard error`);
}

// The human path still refuses in words alone: the document belongs to the
// JSON path, and a person reading the terminal wants the sentence.
const humanRefusal = run(["build", source, "--native", "--runtime", bundle]);
if (humanRefusal.status === 0) failures.push("a refused human build succeeded");
if (humanRefusal.stdout.trim()) failures.push(`a refused human build wrote to standard output: ${JSON.stringify(humanRefusal.stdout.slice(0, 300))}`);
if (!humanRefusal.stderr.trim()) failures.push("a refused human build wrote no reason to standard error");

try {
  rmSync(directory, { recursive: true, force: true });
} catch {
  // A directory that could not be removed is not a reason to fail the run.
}

if (failures.length > 0) {
  console.error("build-json: every build must answer one machine-readable document.\n");
  for (const failure of failures) console.error("  " + failure + "\n");
  process.exit(1);
}

console.log(JSON.stringify({ bundle: true, native: true, attached: true, human: true, failure: true, refusal: true }));
