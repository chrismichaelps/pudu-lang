---
type: module
path: "@root/test-fixtures/lifecycle/target/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Target Main]
---

# Target Main

## Purpose and interface

Lifecycle fixture for a program read against a target release. `main` imports `Std.Probe` and returns `Probe.old() + Probe.fresh()`. `old` is available from `0.1.0`, and `fresh` is added in `0.1.4`.

## Grill Log

- **Q:** What makes `fresh` a problem for this program? **A:** The function is annotated as added in `0.1.4`, after the release the program is read against, so the call is what the target check is expected to report.

## Referenced by

[[architecture/SEMANTICS]]
