---
type: module
path: "@root/test-fixtures/stdlib/UsesSipHash.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Sip Hash]
---

# Uses Sip Hash

## Purpose and interface

Executable fixture for the UsesSipHash surface of the standard library.

Imports:

- `import Std.SipHash as SipHash`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. Key construction from words and bytes

## Referenced by

[[Std SipHash]]
