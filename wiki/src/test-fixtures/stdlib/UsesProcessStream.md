---
type: module
path: "@root/test-fixtures/stdlib/UsesProcessStream.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Process Stream]
---

# Uses Process Stream

## Purpose and interface

A shell command started, with nothing to give it on its input.

Every check below starts a program the same way, so the starting is written once: what each check is about is what it does with the program, not how it began.

Imports:

- `import Std.Process as Process`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. A started program can be waited for and reports its status

## Referenced by

[[Std Process]]
