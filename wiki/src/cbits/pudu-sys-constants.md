---
type: module
path: "@root/packages/pudu/v0.1/cbits/sys/pudu_sys_constants.h"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, native, sys, constants, abi]
aliases: [Pudu Sys Constants, pudu-sys-constants]
---

# Pudu Sys Constants

## Purpose and interface

The constant tables of the system bridge, each an inline function that takes its
selector and returns the value the target's own headers define. The tables were
in the three system headers; the headers now include this file. Included by
`pudu_sys_abi.h`, `pudu_sys_c23.h` and `pudu_sys_posix.h`.

| Function | Selectors answered |
| --- | --- |
| `platform_os` | the operating system name the target reports |
| `platform_arch` | the architecture name |
| `is_little_endian` | the byte order |
| `posix_available` | whether the POSIX interface is present |
| `c_sizeof`, `c_alignof` | sizes and alignments of the C types the bridge names |
| `errno_const` | the errno values |
| `posix_const` | the open, file-mode and similar POSIX flags |
| `c_seek_const` | the seek origins |
| `c_limit` | the integer limits |
| `c_clocks_per_sec` | the clock rate |

The native emitter calls these functions from the generated unit, runtime part
`host_sys_constants`. The interpreter calls the same functions through the
symbol table of the interpreter's system bridge (`Std.Sys.Native`), where the process is the target.

## Algorithm and invariants

- Every table is a `switch` on the selector with a `default` that answers the
  documented unknown value, so a stale selector cannot read past the table.
- Every value comes from a system header the target provides, through the
  preprocessor conditions the headers already use. No number is written here
  for a platform the headers define.
- The file has no dependency beyond the C standard library headers it names,
  so an include from a constants-only unit pulls in no loader and no bridge
  source.
- A value a target does not define is reported by the unknown value of its
  table, not by a compile error, so that a unit built for another target still
  compiles and the guard decides whether to build.

## Negative Logic (Prohibited Paths)

- No hand-written value table per target. The C compiler folds the value from
  the target's headers; a copy here would drift.
- No runtime lookup from inside these functions. They are pure.
- No symbol in this file is exported by the loader. The loader serves the
  remaining bridge symbols only.

## Dependencies and consumers

Included by `pudu_sys_abi.h`, `pudu_sys_c23.h` and `pudu_sys_posix.h`. Called
from generated units through [[Backend Emit Foreign Settled]], and from the
interpreter through the interpreter's system bridge (`Std.Sys.Native`).

## Resolved Grill Log

- **Q:** Why inline functions rather than macros? **A:** A function takes the
  selector as a typed argument, so a mistyped selector is a compile diagnostic
  and the interpreter can call the same name through the symbol table.
- **Q:** Why keep the tables in their own file? **A:** The three headers serve
  different consumers; a constants-only program includes this file alone and
  needs none of the bridge's functions. _Rejected:_ a fourth copy of the tables
  in the emitter.

## Referenced by

[[Backend Emit Foreign Settled]] · `pudu_sys_abi.h` ·
`pudu_sys_c23.h` · `pudu_sys_posix.h` · [[ADR-0035-desktop-target-triples]]
