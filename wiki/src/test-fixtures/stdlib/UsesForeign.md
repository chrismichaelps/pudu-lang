---
type: module
path: "@root/test-fixtures/stdlib/UsesForeign.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign]
---

# Uses Foreign

## Purpose and interface

Calls functions of the system's native library, so the boundary is checked rather than the arithmetic. Text, a narrow integer and two doubles must each arrive as themselves. The functions come from the running program's own symbols rather than from a named library file.

## Grill Log

- **Q:** Why name the running program rather than a library file? **A:** The file's header records that the functions are present on every platform, while a library file is filed under a different name on each one.

## Referenced by

[[00-INDEX]]
