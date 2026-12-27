"""Checks of repositories that hold several packages, run by package-registry.py."""

import shutil

NOW = {"PUDU_MIN_RELEASE_AGE": "0"}


def checks(check, run, git, repository, write, work, github):
    kit = repository("alice", "kit")

    def package(name, version, body, dependencies="", imports=""):
        root = kit / "packages" / name
        title = name.title()
        write(root / "pudu.toml", f'[package]\nname = "@alice/kit/{name}"\nversion = "{version}"\n\n[dependencies]\n{dependencies}')
        write(root / "src" / title / "Amount.pudu", f"module {title}.Amount\n\n{imports}export fn amount() -> Int {{\n  {body}\n}}\n")
        write(root / "test" / f"{title}Test.pudu", f"module {title}Test\n\nimport {title}.Amount as Amount\n\nexport fn main() -> Int {{\n  if Amount.amount() > 0 {{ 1 }} else {{ 0 }}\n}}\n")
        return root

    def commit(message):
        git(kit, "add", "-A")
        git(kit, "commit", "-qm", message)
        git(kit, "push", "-q", "origin", "main")

    write(kit / "pudu.toml", '[workspace]\npackages = [\n  "packages/*", # every library\n  "tools/seed",\n]\nexclude = ["packages/old"]\n')
    write(kit / ".gitignore", "deps/\ncache/\n")
    write(kit / "packages" / "old" / "pudu.toml", "[workspace]\n")
    money = package("money", "1.2.0", "7")
    tax = package("tax", "0.3.0", "Money.amount() + 1", '"@alice/kit/money" = "^1.2"\n', "import Money.Amount as Money\n\n")
    plain = package("plain", "1.0.0", "3")
    seed = kit / "tools" / "seed"
    write(seed / "pudu.toml", '[package]\nname = "seed"\nversion = "0.1.0"\n\n[dependencies]\n"@alice/kit/tax" = "*"\n"@alice/json-kit" = "^1.1"\n')
    write(seed / "src" / "Main.pudu", "module Main\n\nimport JsonKit.Parse as Parse\nimport Tax.Amount as Tax\n\nexport fn main() -> Int {\n  Tax.amount() + Parse.one() - 9\n}\n")

    code, out = run(["install"], tax, NOW)
    check("an install in one package answers the whole workspace", code == 0 and (kit / "pudu.lock").exists() and (kit / "deps" / "@alice" / "json-kit").exists(), out)
    check("a package of a workspace has no lock or deps of its own", not (tax / "pudu.lock").exists() and not (tax / "deps").exists() and "kit/money" not in (kit / "pudu.lock").read_text())
    code, out = run(["run", "src/Main.pudu"], seed)
    check("a program reaches the packages beside it and what they depend on", code == 0, out)
    code, out = run(["deps"], tax)
    check("deps says a package is in the workspace", code == 0 and "in this workspace, 1.2.0" in out, out)

    write(plain / "src" / "Plain" / "Amount.pudu", "module Plain.Amount\n\nimport JsonKit.Parse as Parse\n\nexport fn amount() -> Int {\n  Parse.one()\n}\n")
    code, out = run(["check", "src/Plain/Amount.pudu"], plain)
    check("a package cannot import what only another one declares", code != 0 and "JsonKit" in out, out)
    code, out = run(["install", "@alice/json-kit"], plain, NOW)
    check("installing into one package edits its own manifest", code == 0 and '"@alice/json-kit" = "^' in (plain / "pudu.toml").read_text() and "json-kit" not in (kit / "pudu.toml").read_text(), out)
    code, out = run(["check", "src/Plain/Amount.pudu"], plain)
    check("a package imports what it declares", code == 0, out)
    code, out = run(["install", "@alice/kit/money"], plain, NOW)
    check("a package beside this one is added by the version it has", code == 0 and '"@alice/kit/money" = "^1.2.0"' in (plain / "pudu.toml").read_text(), out)

    manifest = (tax / "pudu.toml").read_text()
    (tax / "pudu.toml").write_text(manifest.replace("^1.2", "^2.0"))
    code, out = run(["install"], tax, NOW)
    check("a package beside this one that does not fit is an error, not a download", code != 0 and "@alice/kit/money" in out and "^2.0" in out, out)
    (tax / "pudu.toml").write_text(manifest)

    commit("packages")
    code, out = run(["test"], kit)
    check("test at the top runs every package's tests", code == 0 and "3/3 suites" in out and "packages/tax" in out, out)
    (money / "src" / "Money" / "Amount.pudu").write_text("module Money.Amount\n\nexport fn amount() -> Int {\n  8\n}\n")
    code, out = run(["test", "--since", "HEAD"], tax)
    check("--since runs a changed package and those that depend on it", code == 0 and "3/3 suites" in out, out)
    git(kit, "checkout", "-q", "--", ".")
    write(tax / "NOTES.md", "new\n")
    code, out = run(["test", "--since", "HEAD"], kit)
    check("--since leaves out what a change does not reach", code == 0 and "1/1 suites" in out, out)
    (tax / "NOTES.md").unlink()
    code, out = run(["test", "--since", "HEAD"], kit)
    check("--since with no change runs nothing", code == 0 and "no package" in out, out)

    code, out = run(["release", "0.3.0"], tax)
    check("a release waits for the packages it needs", code != 0 and "release it first" in out and "@alice/kit/money" in out, out)
    code, out = run(["release", "1.2.0"], money)
    check("a package is released under its own tag", code == 0 and "tagged money/v1.2.0" in out and "created the GitHub release money/v1.2.0" in out, out)
    code, out = run(["release", "0.3.0"], tax)
    check("a release follows once what it needs is out", code == 0 and "tagged tax/v0.3.0" in out, out)
    package("money", "1.3.0", "9")
    commit("money 1.3.0")
    code, out = run(["release", "1.3.0"], money)
    check("one package moves on without the others", code == 0 and "tagged money/v1.3.0" in out, out)

    shop = work / "shop"
    write(shop / "pudu.toml", '[package]\nname = "shop"\n')
    write(shop / "src" / "Main.pudu", "module Main\n\nimport Tax.Amount as Tax\n\nexport fn main() -> Int {\n  Tax.amount() - 10\n}\n")
    code, out = run(["install", "@alice/kit/tax"], shop, NOW)
    lock = (shop / "pudu.lock").read_text() if (shop / "pudu.lock").exists() else ""
    check("a package of a workspace is installed by its name", code == 0 and "+ @alice/kit/tax 0.3.0" in out and "+ @alice/kit/money 1.3.0" in out, out)
    check("the lock records the directory", "?dir=packages/tax#" in lock and "?dir=packages/money#" in lock, lock)
    installed = shop / "deps" / "@alice"
    check("only the package's own files are installed", (installed / "kit+tax" / "src").exists() and not (installed / "kit+tax" / "packages").exists())
    code, out = run(["run", "src/Main.pudu"], shop)
    check("the installed packages run", code == 0, out)
    shutil.rmtree(work / "home" / "cache")
    shutil.rmtree(shop / "deps")
    code, out = run(["install", "--locked"], shop)
    check("a lock alone restores packages of a workspace", code == 0 and (installed / "kit+money" / "pudu.toml").exists(), out)

    # The packages move, and the releases made before stay where they were.
    git(kit, "mv", "packages", "libs")
    top = (kit / "pudu.toml").read_text()
    (kit / "pudu.toml").write_text(top.replace("packages/", "libs/"))
    commit("move the packages")
    fresh = work / "fresh-shop"
    write(fresh / "pudu.toml", '[package]\nname = "fresh-shop"\n')
    code, out = run(["install", "@alice/kit/money@1.2.0"], fresh, NOW)
    check("a release is found where its packages were at the time", code == 0 and "?dir=packages/money#" in (fresh / "pudu.lock").read_text(), out)

    url = f"file://{github.root}/alice/kit"
    pinned = work / "pinned"
    write(pinned / "pudu.toml", f'[package]\nname = "pinned"\n\n[dependencies]\n"@alice/kit/money" = {{ git = "{url}", rev = "money/v1.2.0", dir = "packages/money" }}\n')
    write(pinned / "src" / "Main.pudu", "module Main\n\nimport Money.Amount as Money\n\nexport fn main() -> Int {\n  Money.amount() - 7\n}\n")
    code, out = run(["install"], pinned)
    check("a git dependency names a directory of the repository", code == 0 and "&dir=packages/money#" in (pinned / "pudu.lock").read_text(), out)
    code, out = run(["run", "src/Main.pudu"], pinned)
    check("a package from a directory of a repository runs", code == 0, out)
    write(fresh / "pudu.toml", '[package]\nname = "fresh-shop"\n')
    code, out = run(["install", f"{url}#money/v1.2.0:packages/money"], fresh)
    check("the command line names a directory too", code == 0 and 'dir = "packages/money"' in (fresh / "pudu.toml").read_text(), out)
    for wrong, said in [('dir = "../else"', "not a directory inside"), ('dir = "packages/none"', "packages/none"), ('subdir = "packages/money"', "does not take subdir")]:
        write(fresh / "pudu.toml", f'[package]\nname = "fresh-shop"\n\n[dependencies]\nmoney = {{ git = "{url}", {wrong} }}\n')
        code, out = run(["install"], fresh)
        check(f"a git dependency with {wrong} is refused", code != 0 and said in out, out)

    # Packages that name each other by path, inside a repository and out of it.
    paths = repository("alice", "paths")
    write(paths / "a" / "pudu.toml", '[package]\nname = "a"\n\n[dependencies]\nb = { path = "../b" }\n')
    write(paths / "a" / "src" / "Aa.pudu", "module Aa\n\nimport Bb as Bb\n\nexport fn a() -> Int {\n  Bb.b()\n}\n")
    write(paths / "b" / "pudu.toml", '[package]\nname = "b"\n')
    write(paths / "b" / "src" / "Bb.pudu", "module Bb\n\nexport fn b() -> Int {\n  5\n}\n")
    write(paths / "c" / "pudu.toml", '[package]\nname = "c"\n\n[dependencies]\nd = { path = "../../d" }\n')
    (paths / "linked").symlink_to("a")
    git(paths, "add", "-A")
    git(paths, "commit", "-qm", "two")
    git(paths, "push", "-q", "origin", "main")
    url = f"file://{github.root}/alice/paths"
    for name, holds, said in [("a", True, "+ b"), ("c", False, "outside the repository"), ("linked", False, "linked")]:
        write(fresh / "pudu.toml", f'[package]\nname = "fresh-shop"\n\n[dependencies]\n{name} = {{ git = "{url}", dir = "{name}" }}\n')
        code, out = run(["install"], fresh)
        check(f"a repository's directory {name} is {'followed' if holds else 'refused'}", (code == 0) == holds and said in out, out)
