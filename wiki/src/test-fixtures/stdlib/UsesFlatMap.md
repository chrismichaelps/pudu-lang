---
type: module
path: "@root/test-fixtures/stdlib/UsesFlatMap.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Flat Map]
---

# Uses Flat Map

## Purpose and interface

Checks the flat map with bulk inserts and verification, deletion of even keys with odd keys retained, boundary keys, reuse of deleted slots, and generic text values.

## Grill Log

- **Q:** Why check slot reuse? **A:** Deleted slots are recycled by later inserts, so the fixture checks that reuse leaves the remaining entries intact.

## Referenced by

[[00-INDEX]]
