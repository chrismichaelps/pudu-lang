---
type: module
path: "@root/test-fixtures/aliasdispatch/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, dispatch]
aliases: [Alias Dispatch Main]
---

# Alias Dispatch Main

## Purpose and interface

Executable fixture for method dispatch on built-in values. `main` converts `"hi"` to bytes, reads it back through
the method `toText` (an `Option`) and through `Lib.Decoder.decoded` (a `Result`), sizes a two-entry map by method
and by module call, and returns `viaMethod * 100 + viaModule * 10 + sized`. The expected result is 262.

## Grill Log

- **Q:** Why check both routes to the same conversion? **A:** A method call on a built-in value must reach the
  built-in method even when another module imported under the same type name, so both routes are asserted.

## Referenced by

aliasdispatch/Lib/Decoder
