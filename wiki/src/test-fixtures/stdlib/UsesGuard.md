---
type: module
path: "@root/test-fixtures/stdlib/UsesGuard.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Guard]
---

# Uses Guard

## Purpose and interface

Checks what the web layer refuses. Each refusal is exercised with an attack, and where a refusal could catch ordinary traffic a companion check confirms the legitimate version still passes.

## Grill Log

- **Q:** Why pair each refusal with a legitimate request? **A:** A defence that also refuses real requests has not been tested, so each refusal has a case that must pass.

## Referenced by

[[00-INDEX]]
