---
type: module
path: "@root/test/Pudu/Eval/SystemsApiSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, systems, native]
aliases: [Systems Api Spec]
---

# Systems Api Spec

## Purpose and interface

Checks the built-in native systems shim by calling its exported symbols directly. The test:

1. resolves each shim symbol by name and confirms an unknown name resolves to nothing
2. compares the shim's size and alignment results for the basic C types with the sizes the host
   runtime reports, and checks the alignment of the integer and pointer types
3. checks checked 64-bit addition and multiplication at their overflow boundaries and a normal sum
4. checks that the memory-mapped read refuses a null address and an unaligned address, setting the
   invalid-argument error code and returning zero
5. checks 64-bit atomic store, fetch-add, and load on aligned memory

Exports `testSystemsApiAbiAndGuards`, a single property that is true only when every check passes.

## Grill Log

- **Q:** Why compare against the host runtime's own sizes instead of fixed numbers? **A:** The
  layout of basic types is target-specific, so the reference is taken from the platform the test runs
  on and the shim must match it.
- **Q:** Why do the guard checks restore the error code before each call? **A:** The error code is
  shared state. Clearing it first means a result is attributed to the call that set it, not to an
  earlier one.

## Referenced by

[[00-INDEX]]
