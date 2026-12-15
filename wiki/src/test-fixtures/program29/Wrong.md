---
type: module
path: "@root/test-fixtures/program29/Wrong.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Wrong]
---

# Program29 Wrong

## Purpose and interface

Refusal fixture. Its only line declares `module NotWrong`, which does not match the file name `Wrong`.

## Grill Log

- **Q:** What is refused here? **A:** A module declaration whose name differs from the file that holds it.

## Referenced by

[[Testing]]
