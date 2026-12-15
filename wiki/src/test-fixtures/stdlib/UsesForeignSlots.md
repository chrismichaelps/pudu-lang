---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignSlots.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Slots]
---

# Uses Foreign Slots

## Purpose and interface

Calls a foreign function that writes its result into storage the caller supplies, with a status that says whether the call worked. This is the way many libraries return a resource.

## Grill Log

- **Q:** Where does the result go? **A:** Into a caller-supplied slot. The status says whether the call worked, and the slot carries the value.

## Referenced by

[[00-INDEX]]
