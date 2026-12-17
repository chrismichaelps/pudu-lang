---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Emit/Foreign/Settled.hs"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, backend, emit, foreign, constants]
aliases: [Backend Emit Foreign Settled]
---

# Backend Emit Foreign Settled

## Purpose and interface

Decides which foreign declarations of the system library `pudu_sys` are settled
at compile time, and names the C function that gives each one's value. A
settled declaration is a constant of the target platform: the native emitter
writes a direct call to the inline function in
[[Pudu Sys Constants]] instead of a loader lookup.

```text
settledConstant :: CoreForeign -> Maybe Text
```

`settledConstant` answers `Just` the C function name, `pudu_sys_` followed by the
symbol, for a declaration of library `pudu_sys` whose symbol is in the closed set,
and `Nothing` otherwise.

## Algorithm and invariants

- The closed set is the constant selectors of [[Pudu Sys Constants]]:
  `platform_os`, `platform_arch`, `is_little_endian`, `posix_available`,
  `c_sizeof`, `c_alignof`, `errno_const`, `posix_const`, `c_seek_const`,
  `c_limit` and `c_clocks_per_sec`.
- A declaration is settled only when its library is exactly `pudu_sys` and its
  symbol is one of those names. A symbol with the same name in another library
  is never settled.
- The answer is the C function name only. A selector is an ordinary argument of
  the call, passed as the program wrote it; this module reads no argument. The
  value is the header's.
- A program whose foreign declarations are all settled reports no loader need,
  so the emitter omits the loader marker and the system bridge unit.

## Negative Logic (Prohibited Paths)

- No table of values per platform. A value present here would drift from the
  headers, which the C compiler already reads.
- No settling of a symbol outside the closed set. A declaration with a
  run-time selector is still settled: the selector is an ordinary argument, and
  the C compiler folds the call only when the selector is a literal.
- No prefix matching on symbol names.

## Dependencies and consumers

Consumes the declaration type of the Core layer. Consumed by
[[Backend Emit Foreign]], which calls it before it emits a wrapper, and by
[[Backend Emit]], which chooses the runtime part `host_sys_constants`.

## Grill Log

- **Q:** Why does the compiler not store the value of a settled constant? **A:** A per-platform table would drift from the headers, which the C compiler already reads, so the answer is only the name of the inline function.

- **Q:** Why settle at the call site rather than at load time? **A:** The
  compiler then sees a constant expression and folds it; a load-time value
  costs a lookup and an indirect call on every use. _Rejected:_ keeping every
  constant on the loader path so that only one call form exists.
- **Q:** Why is the library name checked as well as the symbol? **A:** A
  library other than the system bridge may define a symbol with the same name
  and a different meaning. Only the bridge's declarations are settled.

## Referenced by

[[Backend Emit Foreign]] · [[Pudu Sys Constants]] ·
[[ADR-0035-desktop-target-triples]]
