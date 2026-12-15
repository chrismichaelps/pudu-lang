---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignWrongHandle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Foreign Wrong Handle]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Wrong Handle

## Purpose and interface

Refusal fixture for passing one foreign handle type where another is declared. `main` allocates a `Box` with `pudu_ffi_cpp_box_new` and passes it to `pudu_ffi_cpp_box_read`, whose parameter is `Window`. The two handle types are distinct, so the argument is refused.

## Grill Log

- **Q:** What is passed where? **A:** A Box handle is passed to a function declared to take a Window, so two distinct declared handle types are the case refused.

## Referenced by

[[00-INDEX]]
