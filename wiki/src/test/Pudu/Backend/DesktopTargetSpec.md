---
type: module
path: "@root/test/Pudu/Backend/DesktopTargetSpec.hs"
fidelity: Active
tags: [module, test, backend, desktop]
aliases: [Backend Desktop Target Tests]
---

# Backend Desktop Target Tests

## Purpose and interface

`desktopTargetProperties :: [(String, IO Property)]` holds
[[Backend Desktop Target]] to its contract. The names, aliases, candidate lists
and settled-constant checks are pure. Three cases build a desktop target through
[[Backend Toolchain]] with a scratch `PATH`.

## Algorithm and invariants

- Names: the eight canonical triples are each found by their own name, and
  `desktopTargetNames` lists exactly them. Empty text, a system name, an
  architecture alone, a name with a trailing space, `ios-arm64` and
  `linux-musl-x86_64` are not targets.
- Aliases: `arm64-apple-macos`, `x86_64-unknown-linux-musl` and
  `x86_64-pc-windows-gnu` resolve to their canonical triples. The Windows triple's
  suffix is `.exe`.
- Host platforms: `hostPlatform "freebsd"` has the common platform's link flags,
  `-lm -pthread`. A system outside the three named ones is not refused; it gets
  the common platform.
- Candidates: for a Linux host with an `x86_64` machine, `x86_64-linux-gnu` has
  the triple-prefixed `gcc`, `clang` and `cc`, then `hostCompiler`, and
  `aarch64-linux-gnu` has the prefixed names only. On a `darwin` host with an
  `aarch64` machine, `x86_64-apple-darwin` has the prefixed names and then `cc`
  with `-target x86_64-apple-macos11.0`, described by
  `x86_64-apple-darwin-pkg-config`; `aarch64-apple-darwin` has the prefixed names
  and then `hostCompiler` with the `aarch64` target flag. A MinGW target on that
  host has the prefixed names only.
- Missing compiler: with `PUDU_CC` unset and an empty `PATH` directory, a build
  for a foreign-system triple fails with `ToolchainNotFound` naming the three
  prefixed candidates, and publishes nothing.
- Refused compiler: with `PUDU_CC` set to the host `cc`, a build for the foreign
  triple fails with `ToolchainWrongTarget` naming that compiler, the triple and
  non-empty probe output, and publishes nothing.
- Passed over: with `PUDU_CC` unset and a link named `<foreign triple>-gcc` to the
  host `cc` on `PATH`, the link is refused by the probe and the build fails with
  `ToolchainNotFound`, since no other candidate exists on that `PATH`.
- Settled constants: a program that calls only settled constants emits the
  constant call and the `host_sys_constants` part; it carries no loader marker
  and no `host_foreign_sys` part. A program that also calls a shim function keeps
  the loader and the shim.
- Skips: the two compiler cases run only where the host has a `cc`; without one
  they hold trivially.

## Negative Logic

- The compiler cases set `PATH` to a scratch directory and set `PUDU_CC` to the
  host's `cc` or unset it. They depend only on a host `cc`.
- No test that accepts a name by prefix or by partial match.

## Dependencies and consumers

[[Backend Desktop Target]], [[Backend Toolchain]], [[Backend Emit]]. Consumed by
[[Repository Test Runner]].

## Resolved Grill Log

- **Q:** Why test candidate lists as names alongside real builds? **A:** The list
  is pure and runs on any machine. The compiler cases build against a scratch
  `PATH` so they show what discovery does with a compiler named for another
  target. _Rejected:_ a spec that depends on which compilers the CI machine has
  installed for the whole list.

## Referenced by

 [[Backend Desktop Target]] · [[cross-targets]]
