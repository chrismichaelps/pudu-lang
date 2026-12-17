#!/usr/bin/env python3
"""Verify 1:1 parity and strict ASCII sort order between cbits/pudu_sys.c
and packages/pudu/v0.1/lib/Std/Sys/Native.pudu."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
C_FILE = ROOT / "packages/pudu/v0.1/cbits/pudu_sys.c"
PUDU_FILE = ROOT / "packages/pudu/v0.1/lib/Std/Sys/Native.pudu"
CONSTANTS_FILE = ROOT / "packages/pudu/v0.1/cbits/sys/pudu_sys_constants.h"
STD = ROOT / "packages/pudu/v0.1/lib/Std"

# Each selector query in the library and the table that answers it.
SELECTOR_TABLES = {
    "cLimit": "c_limit",
    "cSeekConst": "c_seek_const",
    "errnoConst": "errno_const",
    "posixConst": "posix_const",
    "cSizeof": "c_sizeof",
    "cAlignof": "c_alignof",
}


def selector_tables(header: str) -> dict[str, dict[int, set[str]]]:
    """The C names each table answers, by selector."""
    tables = {}
    for name, body in re.findall(r"pudu_sys_(\w+)\(int32_t \w+\) \{\n(.*?)\n\}", header, re.S):
        cases: dict[int, set[str]] = {}
        for selector, answer in re.findall(r"case (\d+):\s*return (.*?);", body):
            named = re.sub(r"^\(int64_t\)", "", answer)
            named = re.sub(r"^(?:sizeof|_Alignof)\((.*)\)$", r"\1", named)
            cases.setdefault(int(selector), set()).add(named.removeprefix("pudu_"))
        tables[name] = cases
    return tables


def selector_errors() -> tuple[list[str], int]:
    """Library queries whose documented C name is not what the table answers."""
    tables = selector_tables(CONSTANTS_FILE.read_text(encoding="utf-8"))
    errors, checked = [], 0
    for path in sorted(STD.rglob("*.pudu")):
        previous = ""
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            for query, selector in re.findall(r"Sys\.(\w+)\((\d+)i32\)", line):
                if query not in SELECTOR_TABLES:
                    continue
                where = f"{path.relative_to(ROOT)}:{number}"
                answers = tables.get(SELECTOR_TABLES[query], {}).get(int(selector))
                documented = {name for quoted in re.findall(r"`([^`]+)`", previous) for name in quoted.split(" / ")}
                checked += 1
                if answers is None:
                    errors.append(f"{where}: {query}({selector}) has no case in pudu_sys_constants.h")
                elif previous.startswith("///") and documented and not documented & answers:
                    errors.append(f"{where}: documented as {sorted(documented)} but {query}({selector}) answers {sorted(answers)}")
            previous = line
    return errors, checked


def main() -> int:
    c_src = C_FILE.read_text(encoding="utf-8")
    pudu_src = PUDU_FILE.read_text(encoding="utf-8")

    c_syms = re.findall(r'PUDU_SYS_SYM\("([^"]+)",\s*([a-zA-Z0-9_]+)\)', c_src)
    c_names = [name for name, _ in c_syms]
    pudu_names = re.findall(r'symbol\s+"([^"]+)"', pudu_src)

    errors = []

    if len(c_names) != len(set(c_names)):
        errors.append("Duplicate symbol name in pudu_sys_table")
    if len(pudu_names) != len(set(pudu_names)):
        errors.append("Duplicate symbol declaration in Std.Sys.Native")

    if c_names != sorted(c_names):
        errors.append("pudu_sys_table is NOT strictly sorted for bsearch")

    c_set = set(c_names)
    pudu_set = set(pudu_names)
    missing_in_c = sorted(pudu_set - c_set)
    unused_in_pudu = sorted(c_set - pudu_set)

    if missing_in_c:
        errors.append(f"Declared in Std.Sys.Native but missing in pudu_sys.c: {missing_in_c}")
    if unused_in_pudu:
        errors.append(f"Registered in pudu_sys.c but undeclared in Std.Sys.Native: {unused_in_pudu}")

    mismatched, checked = selector_errors()
    errors.extend(mismatched)
    if not checked:
        errors.append("No selector query found in the library")

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    print(f"SYS_MANIFEST_OK symbols={len(c_names)} selectors={checked} sorted=true parity=100%")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
