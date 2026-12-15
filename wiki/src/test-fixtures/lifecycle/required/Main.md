---
type: module
path: "@root/test-fixtures/lifecycle/required/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Required Main]
---

# Required Main

## Purpose and interface

Lifecycle fixture pairing exports with and without a release annotation. `dated` carries `@since("0.1.0")`, `undated` carries none, and a private `hidden` function carries none. `main` calls all three and returns their sum.

## Grill Log

- **Q:** Is a missing release annotation on an export present in this fixture? **A:** Yes. `undated` is an export with no release annotation beside `dated`, which is the input a release-requirement check reads.

## Referenced by

[[architecture/SEMANTICS]]
