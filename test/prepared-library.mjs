// `pudu prepare` keeps the library's products beside the library, and a program
// run there afterwards compiles only itself.
//
// Usage: node test/prepared-library.mjs <path-to-pudu>

import { spawnSync } from "node:child_process";
import { appendFileSync, cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import process from "node:process";

const LIBRARY = "packages/pudu/v0.1/lib";
const PACK = ".products";
// Enough of the library for the program below, so preparing it stays short.
const MODULES = ["Std/Text.pudu", "Std/List.pudu", "Std/Option.pudu", "Std/Index.pudu", "Std/Num.pudu", "Std/Order.pudu"];

const given = process.argv[2];
if (!given) {
  console.error("usage: node test/prepared-library.mjs <path-to-pudu>");
  process.exit(2);
}
const executable = given.includes("/") ? resolve(given) : given;
const root = mkdtempSync(join(tmpdir(), "pudu-prepared-"));
const library = join(root, "lib");
const failures = [];

const run = (args, cache) => {
  const answer = spawnSync(executable, args, {
    cwd: root,
    encoding: "utf8",
    env: { ...process.env, PUDU_LIB: library, PUDU_CACHE: cache },
    timeout: 120000,
  });
  return { status: answer.status, out: answer.stdout, err: answer.stderr };
};
const stored = (directory) =>
  existsSync(directory) ? readdirSync(directory, { recursive: true, withFileTypes: true }).filter((entry) => entry.isFile()).length : 0;
const expect = (held, what) => held || failures.push(what);

// How many products a first run stores in a cache nothing has used.
let fresh = 0;
const firstRun = (label) => {
  fresh += 1;
  const cache = join(root, `cache${fresh}`);
  const answer = run(["run", "Main.pudu"], cache);
  expect(answer.status === 0 && answer.out === "a-b\n", `${label}: ${JSON.stringify(answer)}`);
  return stored(cache);
};

try {
  mkdirSync(join(library, "Std"), { recursive: true });
  for (const name of MODULES) if (existsSync(join(LIBRARY, name))) cpSync(join(LIBRARY, name), join(library, name));
  writeFileSync(
    join(root, "Main.pudu"),
    'module Main\n\nimport Std.List as List\nimport Std.Option as Option\nimport Std.Text as Text\n\nfn main() -> Int {\n  let _said = print(List.take(&["a", "b", "c"], Option.unwrapOr(Text.wholeOf("2"), 0)).join("-"))\n  0\n}\n',
  );
  const unprepared = firstRun("without prepared products");
  const prepared = run(["prepare"], "off");
  expect(prepared.status === 0 && existsSync(join(library, PACK)), `prepare: ${JSON.stringify(prepared)}`);
  const modeOf = (path) => statSync(path).mode;
  expect(modeOf(join(library, PACK)) === modeOf(join(root, "Main.pudu")), "whoever can read the library cannot read its products");
  const afterwards = firstRun("with prepared products");
  expect(afterwards < unprepared, `a prepared library still compiled: ${afterwards} of ${unprepared} products stored`);
  // Two of them are the program's own; the library's are read, save for a
  // module checked again because it spells a name another one here introduces.
  expect(afterwards * 3 <= unprepared, `the library was compiled again: ${afterwards} of ${unprepared} products stored`);
  const known = run(["prepare", "Main.pudu"], "off");
  expect(known.status === 0, `prepare with a program: ${JSON.stringify(known)}`);
  expect(firstRun("a program prepared with the library") === 0, "a prepared program was compiled again");
  const nowhere = run(["run", "Main.pudu"], join(root, "Main.pudu", "cache"));
  expect(nowhere.status === 0 && nowhere.out === "a-b\n", `with no cache directory: ${JSON.stringify(nowhere)}`);

  // A module edited since is compiled from its source.
  appendFileSync(join(library, "Std/Text.pudu"), "\nexport fn preparedAfterwards() -> Int { 1 }\n");
  expect(firstRun("an edited library") > 0, "an edited module was answered from its old product");

  writeFileSync(join(library, PACK), "damaged");
  firstRun("a damaged pack");

  const refused = run(["prepare", "Nowhere.pudu"], "off");
  expect(refused.status === 1 && /cannot read Nowhere\.pudu/.test(refused.err), `a missing program: ${JSON.stringify(refused)}`);
  const option = run(["prepare", "--fast"], "off");
  expect(option.status !== 0 && /unknown option '--fast'/.test(option.err), `an unknown option: ${JSON.stringify(option)}`);
  if (failures.length === 0) console.log(JSON.stringify({ unprepared, prepared: afterwards }));
} finally {
  rmSync(root, { recursive: true, force: true });
}

if (failures.length > 0) {
  console.error("prepared library:\n  " + failures.join("\n  "));
  process.exit(1);
}
