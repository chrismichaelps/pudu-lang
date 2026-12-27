"""Checks of what `pudu test` remembers and of packages tested side by side, run by package-registry.py."""

import time

MAIN = "module {name}\n\n{imports}export fn main() -> Int {{\n{body}\n}}\n"
OUTSIDE = {
    "Clock": ("import Std.Time as Time\n\n", "  if Time.monotonicNanos() > 0 { 1 } else { -1 }"),
    "File": ("import Std.Io as Io\n\n", '  if Io.exists("pudu.toml") { 1 } else { -1 }'),
    "Thread": ("import Std.Concurrent as Concurrent\n\n", "  match Concurrent.start(fn() -> () { () }) {\n    case Ok(_) => 1\n    case Err(_) => -1\n  }"),
}


def checks(check, run, write, work):
    solo = work / "remembered"
    write(solo / "pudu.toml", '[package]\nname = "remembered"\nversion = "0.1.0"\n')
    write(solo / "src" / "Sum.pudu", "module Sum\n\nexport fn sum(a: Int, b: Int) -> Int {\n  a + b\n}\n")
    pure = solo / "test" / "PureTest.pudu"
    write(pure, MAIN.format(name="PureTest", imports="import Sum as Sum\n\n", body='  print("adding")\n  if Sum.sum(1, 1) == 2 { 3 } else { -1 }'))
    write(solo / "test" / "Shared.pudu", "module Shared\n\nexport fn one() -> Int {\n  1\n}\n")
    for name, (imports, body) in OUTSIDE.items():
        write(solo / "test" / f"{name}Test.pudu", MAIN.format(name=f"{name}Test", imports=imports, body=body))

    code, first = run(["test"], solo)
    check("a first run runs every suite", code == 0 and "4/4 suites" in first and "unchanged" not in first, first)
    code, out = run(["test"], solo)
    lines = {line.split()[1]: line for line in out.splitlines() if line.startswith("  PASS")}
    check("a suite that asked nothing outside is remembered", code == 0 and "PureTest.pudu  3 held, unchanged" in out and "adding" not in out, out)
    check("the summary counts what is remembered", first.splitlines()[-1] == out.splitlines()[-1], out)
    check("a library is still reported as one", "SKIP  Shared.pudu" in out, out)
    for name in OUTSIDE:
        check(f"a suite that reaches outside always runs: {name}", "unchanged" not in lines[f"{name}Test.pudu"], out)
    code, out = run(["test", "--rerun"], solo)
    check("--rerun runs what is remembered", code == 0 and "unchanged" not in out and "adding" in out, out)
    code, out = run(["test", "test/PureTest.pudu"], solo)
    check("a file asked for by name runs", code == 0 and "adding" in out, out)
    code, out = run(["test"], solo, {"PUDU_CACHE": "off"})
    check("without a cache every suite runs", code == 0 and "unchanged" not in out, out)

    write(solo / "src" / "Sum.pudu", "module Sum\n\nexport fn sum(a: Int, b: Int) -> Int {\n  a - b\n}\n")
    code, out = run(["test"], solo)
    check("a change in what a suite imports runs it again", code != 0 and "1 check did not hold" in out, out)
    code, out = run(["test"], solo)
    check("a failure is never remembered", code != 0 and "FAIL  PureTest.pudu" in out, out)
    for arguments, problem in [(["--jobs", "0"], "one or more"), (["--jobs"], "needs a value"), (["--sinc"], "unknown option"), (["--since", "HEAD", "test"], "not both")]:
        code, out = run(["test", *arguments], solo)
        check(f"test refuses {' '.join(arguments)}", code != 0 and problem in out, out)

    many = work / "side-by-side"
    write(many / "pudu.toml", '[workspace]\npackages = ["packages/*"]\n')
    names = ["alpha", "beta", "gamma", "delta"]
    for name in names:
        write(many / "packages" / name / "pudu.toml", f'[package]\nname = "{name}"\nversion = "0.1.0"\n')
        write(many / "packages" / name / "here.txt", name)
        write(many / "packages" / name / "test" / "HereTest.pudu", MAIN.format(
            name="HereTest", imports="import Std.Concurrent as Concurrent\nimport Std.Io as Io\n\n",
            body=f'  let _ = Concurrent.sleep(1500)\n  print("in {name}")\n  match Io.read("here.txt") {{\n    case Ok(text) => if text == "{name}" {{ 1 }} else {{ -1 }}\n    case Err(_) => -1\n  }}'))
    run(["test"], many)
    started = time.time()
    code, out = run(["test", "--jobs", "4"], many)
    together = time.time() - started
    started = time.time()
    run(["test", "--jobs", "1"], many)
    apart = time.time() - started
    check("each package runs from its own directory", code == 0 and "4/4 suites" in out, out)
    check("packages are tested side by side", apart - together > 3, f"{together:.1f}s against {apart:.1f}s")
    order = [line for line in out.splitlines() if line.startswith(("packages/", "in "))]
    check("their output stays whole and in order", order == [line for name in sorted(names) for line in (f"packages/{name}", f"in {name}")], out)

    write(many / "packages" / "beta" / "test" / "HereTest.pudu", MAIN.format(name="HereTest", imports="", body="  exit(0)\n  1"))
    code, out = run(["test"], many)
    check("a package that ends before its count has failed", code != 0 and "ended before its tests did" in out and "3/4 suites" in out, out)
