---
type: module
path: "@root/test-fixtures/stdlib/UsesHttpAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Http All]
---

# Uses Http All

## Purpose and interface

Checks every export of the HTTP module against the wire form each name stands for. Header names are checked against the spelling sent on the wire, and status classes are checked at their boundaries (199, 200, 299 and 300).

## Grill Log

- **Q:** Why check the status boundaries? **A:** A range written with the wrong comparison is right everywhere except at its ends.

## Referenced by

[[00-INDEX]]
