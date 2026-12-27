---
type: module
path: "@root/test-fixtures/stdlib/UsesProcessAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Process All]
---

# Uses Process All

## Purpose and interface

A shell command run to completion, with nothing on its input. It also covers `find`: a program found by
name, a program found by path, an absent program, a directory, and a file that may not run.

Imports:

- `import Std.Bytes as Bytes`
- `import Std.Env as Env`
- `import Std.Fs as Fs`
- `import Std.Process as Process`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A program that finished, with what it wrote and the status it left.

## Referenced by

[[Std Bytes]] · [[Std Env]] · [[Std Fs]] · [[Std Process]] · [[Std Result]]
