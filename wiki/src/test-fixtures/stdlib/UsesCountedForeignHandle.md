---
type: module
path: "@root/test-fixtures/stdlib/UsesCountedForeignHandle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, counted]
aliases: [Uses Counted Foreign Handle]
grammar: "[[grammar/pudu]]"
---

# Uses Counted Foreign Handle

## Purpose and interface

Executable fixture for a counted foreign handle. `reference` returns `counted Box by drop`, and `drop` is the release over `pudu_ffi_cpp_drop_reference`. The library counts references and returns the same pointer for each one. Inside `unsafe(foreign)` the fixture takes two references, checks the library's count is 2, reads both, drops one, checks the count falls to 1 and that the other is still readable, drops the second, and checks the count is 0. `main` returns the number of checks that held.

## Grill Log

- **Q:** Why does the fixture read the other reference after dropping one? **A:** The file comment says the other reference is untouched by the first being dropped. Reading after each drop confirms that one release does not invalidate the remaining reference.

## Referenced by

[[00-INDEX]]
