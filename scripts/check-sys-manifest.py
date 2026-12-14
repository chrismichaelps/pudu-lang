#!/usr/bin/env python3
"""Verify 1:1 parity and strict ASCII sort order between cbits/pudu_sys.c
and packages/pudu/v0.1/lib/Std/Sys/Native.pudu."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
C_FILE = ROOT / "packages/pudu/v0.1/cbits/pudu_sys.c"
PUDU_FILE = ROOT / "packages/pudu/v0.1/lib/Std/Sys/Native.pudu"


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

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    print(f"SYS_MANIFEST_OK symbols={len(c_names)} sorted=true parity=100%")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
