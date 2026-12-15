---
type: module
path: "@root/test-fixtures/aliasdispatch/Lib/Decoder.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, dispatch]
aliases: [Alias Dispatch Decoder]
---

# Alias Dispatch Decoder

## Purpose and interface

Helper module for the alias dispatch fixture. `decoded` takes a byte reference and returns the module's `Result`
from `Std.Bytes.toText`, mapping a failure to `"not text"`. `counted` returns `Std.Map.size` of a string-to-integer
map. Both are reached from `Main` through the module name, not through the type's built-in method.

## Grill Log

- **Q:** Why does this module wrap calls that a method could make directly? **A:** The fixture checks that a
  module-qualified call answers a `Result` while the method on the same value answers an `Option`, so the two
  routes must not be merged.

## Referenced by

aliasdispatch/Main
