---
type: module
path: "@root/test-fixtures/stdlib/UsesMurmur3.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Murmur3]
---

# Uses Murmur3

## Purpose and interface

Executable fixture for the UsesMurmur3 surface of the standard library.

Imports:

- `import Std.Murmur3 as Murmur3`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 2. rotL32 bit rotation across word boundaries

## Referenced by

[[Std Murmur3]]
