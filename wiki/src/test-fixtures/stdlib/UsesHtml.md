---
type: module
path: "@root/test-fixtures/stdlib/UsesHtml.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Html]
---

# Uses Html

## Purpose and interface

Checks the page rendering module. The claim is that text placed in a page cannot place markup in one. Every check compares values, since rendering reads nothing outside the view it is given.

## Grill Log

- **Q:** Can text supplied to a page become markup? **A:** The checks require that it cannot, so escaping is part of rendering rather than a caller's duty.

## Referenced by

[[00-INDEX]]
