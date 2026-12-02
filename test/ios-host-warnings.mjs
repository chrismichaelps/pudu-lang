import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

/* Compiles the iOS host for the simulator and the device SDK with every
   warning an error. Application builds do not use -Werror, so a newer SDK's
   deprecations cannot fail a person's build; this gate is where they surface.
   The generated program header is replaced by a stub with its one entry. */

const cbits = join("packages", "pudu", "v0.1", "cbits");
const stub = mkdtempSync(join(tmpdir(), "pudu-ios-host-"));
writeFileSync(join(stub, "pudu_program.h"), "int pudu_program_run(int argc, char **argv);\n");

const targets = [
  { sdk: "iphonesimulator", triple: "arm64-apple-ios15.0-simulator" },
  { sdk: "iphoneos", triple: "arm64-apple-ios15.0" },
];

for (const { sdk, triple } of targets) {
  const root = execFileSync("xcrun", ["--sdk", sdk, "--show-sdk-path"], { encoding: "utf8" }).trim();
  execFileSync("xcrun", ["--sdk", sdk, "clang", "-fsyntax-only", "-fobjc-arc", "-x", "objective-c", "-target", triple,
    "-isysroot", root, "-Wall", "-Wextra", "-Werror", "-I", cbits, "-I", stub, join(cbits, "pudu_ios_host.m")], { stdio: "inherit" });
  console.log(`ios host: ${sdk} clean`);
}
