---
type: decision
status: ACCEPTED
date: 2026-12-14
tags: [decision, native, backend, toolchain, desktop, cross-build]
aliases: [Desktop Target Triples, ADR-0035]
---

# ADR-0035 — A desktop target is a triple the C compiler proves

## Context

`pudu build --native` writes one C11 translation unit and compiles it with a
C11 compiler found on the build machine. Every platform constant the unit
needs (the system name, the byte order, pointer and integer sizes, errno
values, open and seek flags, clock rates) reaches the program through the
foreign loader at run time: a symbol lookup and an indirect call for each use.
A program that uses only constants still carries the loader and the system
bridge unit. Building for another desktop system needs the compiler to target
that system, and discovery has never named a target. An environment variable
that selects a compiler would produce a binary for the build machine without
any complaint.

## Decision

### Settled constants

The constant tables leave the three system headers and move to
`cbits/sys/pudu_sys_constants.h`, which those headers include. Each table is an
inline function that takes its selector. The native emitter calls the function
directly from the generated unit (runtime part `host_sys_constants`), so the
selected target's own headers give the value and the C compiler folds it. A
program whose foreign calls are all settled constants needs neither the loader
nor the system bridge unit. [[Backend Emit Foreign Settled]] decides which
declarations are settled. The interpreter calls the same functions through the
symbol table, where the process is the target.

### Desktop triples

Eight triples form the closed set: `aarch64-linux-gnu`, `x86_64-linux-gnu`,
`aarch64-linux-musl`, `x86_64-linux-musl`, `aarch64-apple-darwin`,
`x86_64-apple-darwin`, `aarch64-w64-mingw32` and `x86_64-w64-mingw32`. A closed
alias table accepts the unknown-vendor forms, the `arm64` spellings and
`pc-windows-gnu`. Nothing else is a name. Each platform (glibc, musl, macOS,
Windows) is one prebuilt record holding its system name, preprocessor
condition, link flags, loader flags, output suffix and whether a large unit
may be split. Each architecture is one record holding its name and its
preprocessor condition. A desktop target is a triple, its architecture record
and its platform record. No code path dispatches on a platform name.

### Toolchain selection

A toolchain request names an optional desktop target. Nothing means the host
build, unchanged. `PUDU_CC` is used as given, and the guard catches a compiler
that builds for something else. Without `PUDU_CC`, the candidates for the
target are tried in order, and when none is found the build refuses with `E6002`
naming every candidate it looked for. The guard is a set of preprocessor lines
that end the unit with `#error` when the compiler does not build for the
triple. Link flags, host sources and splitting follow the target platform, not
the machine running the compiler. The TLS library of another target is asked of
`<triple>-pkg-config`. Compiler arguments and the guard are part of the cache
key.

### Command line

`pudu build --native --target <triple>` writes an executable; the default name
gains `.exe` for Windows. Mobile names keep building libraries and
applications ([[ADR-0029-native-mobile-targets]]). Without `--native`,
`--target` still names a runtime pack. The compiler installs no cross compiler
and no system header.

### Checks

The sys-manifest check confirms that each selector in the `Std.C` and
`Std.Posix` modules matches the constant its doc comment names in the C table.
The cross-target gate builds a constants program for every target whose
compiler is present, checks the binary format and machine, runs the binary
where the machine can, and compares values that differ between systems.

## Rejected

- A hand-written table of values per target. _Rationale:_ it drifts from the
  headers, and the C compiler already knows the values.
- A target flag passed to every compiler. _Rationale:_ only some compilers
  accept one.
- Trusting `PUDU_CC` without a guard. _Rationale:_ a host compiler would
  silently produce a host binary.
- One sum type shared with mobile targets. _Rationale:_ a library entered by a
  host application and an executable need different fields.

## Consequences

A constants-only program links no loader on any desktop target. The system
bridge keeps its 183-symbol table, which still includes the constants for the
interpreter; native code does not reach the constants through that table. Discovery gains a named target, so a build for
another system either produces a binary for that system or refuses before any
compiler runs. Mobile targets keep their own records, and the desktop and mobile
paths share no dispatch.

## Referenced by

[[decisions/_MOC]] · [[ADR-0029-native-mobile-targets]] · [[Backend Native Target]] ·
[[Backend Desktop Target]] · [[Backend Toolchain]] · [[Deployment Targets]] ·
[[Pudu Sys Constants]]
