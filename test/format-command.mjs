// Runs `pudu fmt` over files it can and cannot read.
//
// Usage: node test/format-command.mjs <pudu>
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const pudu = process.argv[2];
if (pudu === undefined) {
  console.error("usage: node test/format-command.mjs <pudu>");
  process.exit(2);
}

const LOOSE = "module Loose\n\nfn main() -> Int {   0 }\n";
const UNCLOSED = "module Unclosed\n\nfn main() -> Int {   \"open\n 0 }\n";
const NOT_TEXT = Buffer.from([0x6d, 0xff, 0xfe, 0x0a]);

const directory = mkdtempSync(join(tmpdir(), "pudu-format-"));
const place = (name) => join(directory, name);
const failures = [];
const expect = (name, held, detail) => {
  if (!held) failures.push(`${name}\n    ${detail}`);
};

const format = (...args) => {
  const run = spawnSync(pudu, ["fmt", ...args], { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"], timeout: 60_000 });
  return { status: run.status, shown: `exit ${run.status}\n${run.stdout}${run.stderr}` };
};

try {
  writeFileSync(place("Loose.pudu"), LOOSE);
  writeFileSync(place("Unclosed.pudu"), UNCLOSED);
  writeFileSync(place("Bytes.pudu"), NOT_TEXT);

  const checked = format("--check", place("Loose.pudu"));
  expect("--check fails on a file it would change", checked.status === 1, checked.shown);
  expect("--check writes nothing", readFileSync(place("Loose.pudu"), "utf8") === LOOSE, checked.shown);

  const mixed = format(place("Unclosed.pudu"), place("Bytes.pudu"), place("Loose.pudu"));
  expect("a file that cannot be read fails the command", mixed.status === 1, mixed.shown);
  expect("an unclosed text leaves its file as it was", readFileSync(place("Unclosed.pudu"), "utf8") === UNCLOSED, mixed.shown);
  expect("a file that is not text is left as it was", readFileSync(place("Bytes.pudu")).equals(NOT_TEXT), mixed.shown);
  expect("the other files are still formatted", readFileSync(place("Loose.pudu"), "utf8") !== LOOSE, mixed.shown);

  const again = format("--check", place("Loose.pudu"));
  expect("a formatted file passes --check", again.status === 0, again.shown);

  const misspelt = format("-/-chek", place("Loose.pudu"));
  expect("an option switched off is still held to its name", misspelt.status !== 0, misspelt.shown);
} finally {
  rmSync(directory, { recursive: true, force: true });
}

if (failures.length > 0) {
  console.error(`pudu fmt:\n\n  ${failures.join("\n  ")}\n`);
  process.exit(1);
}
console.log("pudu fmt: every check passed");
