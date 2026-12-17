---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignHandles.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Handles]
---

# Uses Foreign Handles

## Purpose and interface

Creates, reads and deletes a native handle, and reads back a deletion count the native side keeps, so the fixture can compare that count before and after the scope.

## Grill Log

- **Q:** How is release observed? **A:** Through the native deletion count read before and after the handle's scope.

## Referenced by

[[00-INDEX]]
