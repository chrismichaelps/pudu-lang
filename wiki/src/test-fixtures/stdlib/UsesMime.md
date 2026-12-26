---
type: module
path: "@root/test-fixtures/stdlib/UsesMime.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Mime]
---

# Uses Mime

## Purpose and interface

Executable fixture for the UsesMime surface of the standard library. It also covers `sniff`: known forms
answer their media type, and text, pages and vector images answer `None`.

Imports:

- `import Std.Mime as Mime`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. Parse valid media type with parameters

## Referenced by

[[Std Mime]]
