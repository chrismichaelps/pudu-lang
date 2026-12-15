---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignHandleCleanup.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Handle Cleanup]
---

# Uses Foreign Handle Cleanup

## Purpose and interface

Creates a native handle through the foreign boundary and releases it when the scope ends, using the delete function declared as the handle's owner.

## Grill Log

- **Q:** Who releases the handle? **A:** The declaration names the delete function, so the handle is released by the declared owner rather than by the caller.

## Referenced by

[[00-INDEX]]
