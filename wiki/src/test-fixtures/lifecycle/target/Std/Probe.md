---
type: module
path: "@root/test-fixtures/lifecycle/target/Std/Probe.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Std Probe]
---

# Std Probe

## Purpose and interface

Lifecycle fixture for a standard-library-style module that the target program imports. It exports `old`, available from `0.1.0`, and `fresh`, added in `0.1.4`. The module name `Std.Probe` places it under the standard library path.

## Grill Log

- **Q:** Why is `fresh` annotated with the release it was added in? **A:** So a program targeting an earlier release can be checked against it. The file's doc comment states it was added after the release the program claims to support.

## Referenced by

[[architecture/SEMANTICS]]
