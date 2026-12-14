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
[[Backend Desktop Target]] to its contract. The pure policy runs without any
compiler installed.

## Algorithm and invariants

- Names: the eight canonical triples are each found by their own name, and
  `desktopTargetNames` lists exactly them. A runtime-pack name, a partial name
  and an architecture alone are not targets.
- Aliases: each closed alias resolves to the same record as its canonical
  triple. An unknown-vendor form, an `arm64` spelling and `pc-windows-gnu` are
  accepted; a triple with an unlisted vendor or system is refused.
- Candidates: for a Linux host and an Apple target, the list is the triple-prefixed
  `gcc`, `clang` and `cc` only. For a host sharing the target's system and
  architecture, the plain `cc` is appended. For a macOS host and macOS target,
  the candidate is `cc` with `-target <arch>-apple-macos11.0`.
- Guard: each platform's guard contains its system macro and architecture
  macro, ends with `#error`, and the musl guard refuses the glibc macro.
- Refusals: an unknown name is `Nothing`; a host outside the four platforms
  has no platform record.

## Negative Logic

- No test that installs a compiler or reads the host's `PATH`. Candidate
  discovery is tested as a list of names only.
- No test that accepts a name by prefix or by partial match.

## Dependencies and consumers

[[Backend Desktop Target]], [[Backend Toolchain]]. Consumed by
[[Repository Test Runner]].

## Resolved Grill Log

- **Q:** Why test candidates as names rather than by running them? **A:** The
  process path is covered by the toolchain tests with scripted compilers;
  this spec holds only the pure list, so it runs on any machine. _Rejected:_
  a spec that depends on which compilers the CI machine has installed.

## Referenced by

 [[Backend Desktop Target]] · [[cross-targets]]
