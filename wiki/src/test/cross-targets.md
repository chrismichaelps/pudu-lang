---
type: module
path: "@root/test/cross-targets.mjs"
fidelity: Active
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, cli, native, desktop, cross]
aliases: [Cross Target Gate]
---

# Cross Target Gate

## Purpose and interface

`node test/cross-targets.mjs [--require <triple>,<triple>]` builds one constants
program for each of the eight desktop triples in [[Backend Desktop Target]],
using the compiler named by the `PUDU` environment variable (default `pudu`).
`--require` names triples that must build and may not be skipped; a name outside
the eight throws before any build.

## Algorithm and invariants

- The program is embedded in the script. It prints one line of seven values:
  `platformOs`, `sizeofLong`, `O_CREAT`, `MAP_ANONYMOUS`, `AF_INET6`, `EAGAIN`
  and `platformArch`. The first and last are read through foreign calls to
  `Std.Sys.Native`; the others come from the settled constants of
  [[Pudu Sys Constants]].
- Expected values are per system, not host values. Linux, macOS and Windows
  each have a fixed row for the first six values: `EAGAIN` is 11 on Linux, 35 on
  macOS and 11 on Windows, and `MAP_ANONYMOUS` is -1 on Windows. The architecture
  id is 1 for `x86_64` and 2 for `aarch64`. Every run's output is compared
  exactly with the expected line for its target.
- Each target is built twice, in a temporary directory that is removed at exit:
  `pudu build Main.pudu --native --target <triple> -o <file>` with
  `PUDU_CACHE=off` and `PUDU_C_UNITS=1`, then the same with `PUDU_C_UNITS=3`. The
  split build runs only when the single-unit build passed. Each build's file is
  checked and run as below.
- A non-zero build whose output contains `E6002` (no candidate found, or a
  `PUDU_CC` that refuses the target) is reported as skipped, unless the triple is
  required; any other failed build fails.
- Any `warning:` in the build output fails the target.
- The file header is checked for every built target, whether or not it runs:
  ELF `e_machine` for Linux, Mach-O `cputype` for macOS, PE machine for Windows.
  A mismatch fails.
- A built file runs only where the gate has a runner:
  - an `apple-darwin` target on a macOS host, directly for the native
    architecture, or through `arch -x86_64` for the other;
  - a `linux-gnu` target on a Linux host, directly for the native architecture,
    or through `qemu-<arch>` with `-L /usr/<triple>` when that tool is present;
  - a `mingw32` target on a Windows host of the native architecture.
- A required `linux-gnu` target on a Linux host with no runner fails, so a
  required glibc target is always run, natively or through `qemu`.
- Any other built target is reported as `ok <triple>: built` and passes on its
  format check alone. The musl targets are never run by the gate.
- A run passes when its exit status is zero and its output equals the expected
  line.
- Output is `ok <triple>: built and ran` or `ok <triple>: built` on stdout,
  `skip <triple>: no compiler` on stdout, and `FAIL <triple>: ...` on stderr.

## Negative Logic

- A required target whose compiler is missing fails. A skip is never reported
  for a required target. A required glibc target that no runner reaches on a
  Linux host fails too.
- A failed build, a compiler warning, a format mismatch or a failed run fails
  that target.
- The gate exits non-zero when any target fails, and also when no target passes.
- No triple outside [[Backend Desktop Target]] is built.

## Dependencies and consumers

[[Backend Desktop Target]], [[Backend Emit Foreign Settled]],
[[Pudu Sys Constants]], [[Pudu CLI]]. CI runs the gate in the "runtime and
tooling gates" job of `ci.yml` with `--require x86_64-linux-gnu,aarch64-linux-gnu,x86_64-w64-mingw32`.

## Resolved Grill Log

- **Q:** Why compare against expected values per target rather than against the
  host? **A:** Some values differ by system and are the point of the check; the
  host result would hide a constant taken from the wrong headers. _Rejected:_
  comparing every line with the host output.
- **Q:** Why check the binary format as well as the run? **A:** A binary built
  for another machine cannot run here, so the format is the only evidence
  for a target this machine cannot execute.

## Referenced by

[[Backend Desktop Target Tests]] · [[ADR-0035-desktop-target-triples]]
