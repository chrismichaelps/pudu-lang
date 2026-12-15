---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignHandleEarlyReturn.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Handle Early Return]
---

# Uses Foreign Handle Early Return

## Purpose and interface

Creates a native handle and returns early. The check is that the owning delete still runs on the early return path.

## Grill Log

- **Q:** Does an early return skip release? **A:** It must not. The owning release runs on every exit from the scope.

## Referenced by

[[00-INDEX]]
