#!/usr/bin/env python3
"""Write @since for every exported top-level declaration of Std and Ark.

The first release tag whose library exports (module, name) gives its version;
names no tag exports take the next release. Each module header takes the
earliest version among its exports; a declaration whose version is later
carries its own @since. Existing @since attributes are kept.

usage: scripts/lifecycle-backfill.py NEXT_RELEASE [--check]
"""

import re
import subprocess
import sys
from pathlib import Path

LIBRARY = Path("packages/pudu/v0.1/lib")
TAGS = ["v0.1.0", "v0.1.1", "v0.1.2", "v0.1.3"]
ROOTS = ("Std/", "Ark/")
EXPORT = re.compile(
    r"^export\s+(?:async\s+|unsafe(?:\([^)]*\))?\s+)*"
    r"(?:fn|type|const|trait|macro)\s+([A-Za-z_][A-Za-z0-9_]*)"
)
SINCE = re.compile(r'^@since\(')


def module_of(relative):
    return relative[: -len(".pudu")].replace("/", ".")


def exports(text):
    return [match.group(1) for line in text.splitlines() if (match := EXPORT.match(line))]


def git(*arguments):
    return subprocess.run(["git", *arguments], check=True, capture_output=True, text=True).stdout


def first_releases():
    seen = {}
    for tag in TAGS:
        version = tag[1:]
        for path in git("ls-tree", "-r", "--name-only", tag, "--", str(LIBRARY)).splitlines():
            relative = path[len(str(LIBRARY)) + 1:]
            if not path.endswith(".pudu") or not relative.startswith(ROOTS):
                continue
            module = module_of(relative)
            for name in exports(git("show", f"{tag}:{path}")):
                seen.setdefault((module, name), version)
    return seen


def key(version):
    return tuple(int(part) for part in version.split("."))


def attribute_start(lines, index):
    while index > 0 and lines[index - 1].startswith("@"):
        index -= 1
    return index


def has_since(lines, start, end):
    return any(SINCE.match(line) for line in lines[start:end])


def backfill(path, seen, next_release):
    relative = path.relative_to(LIBRARY).as_posix()
    module = module_of(relative)
    lines = path.read_text().split("\n")
    module_line = next((index for index, line in enumerate(lines) if line.startswith("module ")), None)
    if module_line is None:
        return False
    declarations = [
        (index, match.group(1))
        for index, line in enumerate(lines)
        if (match := EXPORT.match(line))
    ]
    if not declarations:
        return False
    versions = {name: seen.get((module, name), next_release) for _, name in declarations}
    header_start = attribute_start(lines, module_line)
    header = None
    for line in lines[header_start:module_line]:
        if SINCE.match(line):
            header = line[len('@since("'):-len('")')]
    inserts = []
    if header is None:
        header = min(versions.values(), key=key)
        inserts.append((header_start, f'@since("{header}")'))
    for index, name in declarations:
        start = attribute_start(lines, index)
        if has_since(lines, start, index):
            continue
        if key(versions[name]) > key(header):
            inserts.append((start, f'@since("{versions[name]}")'))
    if not inserts:
        return False
    for index, line in sorted(inserts, reverse=True):
        lines.insert(index, line)
    path.write_text("\n".join(lines))
    return True


def main():
    if len(sys.argv) < 2 or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[1]):
        print(__doc__.strip().splitlines()[-1], file=sys.stderr)
        return 2
    next_release = sys.argv[1]
    check = "--check" in sys.argv[2:]
    seen = first_releases()
    changed = []
    for path in sorted(LIBRARY.rglob("*.pudu")):
        if not path.relative_to(LIBRARY).as_posix().startswith(ROOTS):
            continue
        if check:
            original = path.read_text()
            if backfill(path, seen, next_release):
                changed.append(path)
            path.write_text(original)
        elif backfill(path, seen, next_release):
            changed.append(path)
    for path in changed:
        print(path)
    print(f"{len(changed)} files {'need @since' if check else 'updated'}; {len(seen)} names found in release tags")
    return 1 if check and changed else 0


if __name__ == "__main__":
    sys.exit(main())
