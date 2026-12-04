// The compiler ships exactly one library namespace, Std. A second namespace
// would reach every installation and every user's imports, so it is admitted
// only by changing this list in review, never by adding a directory.
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import assert from "node:assert/strict";

const SHIPPED = ["Std"];
const root = resolve(new URL("..", import.meta.url).pathname);
const packageRoot = join(root, "packages", "pudu", "v0.1");
const library = join(packageRoot, "lib");

const directories = readdirSync(library).filter((name) => statSync(join(library, name)).isDirectory()).sort();
assert.deepEqual(directories, SHIPPED, `lib/ holds exactly the shipped namespaces`);

const cabal = readFileSync(join(packageRoot, "pudu.cabal"), "utf8");
const globbed = [...new Set([...cabal.matchAll(/\blib\/([A-Za-z]+)\//gu)].map((match) => match[1]))].sort();
assert.deepEqual(globbed, SHIPPED, "pudu.cabal data-files install exactly the shipped namespaces");

const policy = [
  ["src/Pudu/Compiler/Library.hs", /^isStandardModule \(ModuleName segments\) = NonEmpty\.head segments == "Std"$/mu],
  ["src/Pudu/Lifecycle/Constants.hs", /^languagePackages = Set\.fromList \["Std"\]$/mu],
];
for (const [path, expected] of policy) {
  assert.match(readFileSync(join(packageRoot, path), "utf8"), expected, `${path} admits exactly the shipped namespaces`);
}

// With a compiler, a module in an unshipped namespace placed beside Std must
// still be refused: the policy, not the directory listing, decides. The same
// library resolves a Std import, so the refusal is not a broken setup.
const [compiler] = process.argv.slice(2);
if (compiler) {
  const scratch = mkdtempSync(join(tmpdir(), "pudu-namespaces-"));
  try {
    const planted = join(scratch, "lib");
    mkdirSync(join(planted, "Engine"), { recursive: true });
    symlinkSync(join(library, "Std"), join(planted, "Std"));
    writeFileSync(join(planted, "Engine", "Math.pudu"), "module Engine.Math\n\nexport fn zero() -> Int { 0 }\n");
    const check = (name, body) => {
      const program = join(scratch, name);
      writeFileSync(program, body);
      return spawnSync(compiler, ["check", program], { encoding: "utf8", timeout: 60_000, env: { ...process.env, PUDU_LIB: planted } });
    };
    const shipped = check("Shipped.pudu", "module Shipped\n\nimport Std.Option as Option\n\nexport fn main() -> Int { Option.unwrapOr(Some(0), 1) }\n");
    assert.equal(shipped.status, 0, `a Std import resolves through the planted library:\n${shipped.stdout}${shipped.stderr}`);
    const unshipped = check("Unshipped.pudu", "module Unshipped\n\nimport Engine.Math as Math\n\nexport fn main() -> Int { Math.zero() }\n");
    assert.notEqual(unshipped.status, 0, "a module beside Std outside the shipped namespaces is refused");
  } finally {
    rmSync(scratch, { recursive: true, force: true });
  }
}
process.stdout.write(`shipped-namespaces=${SHIPPED.join(",")}\n`);
