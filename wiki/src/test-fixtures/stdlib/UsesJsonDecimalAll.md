---
type: module
path: "@root/test-fixtures/stdlib/UsesJsonDecimalAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, encoding]
aliases: [Uses Json Decimal All]
---

# Uses Json Decimal All

## Purpose and interface

Checks every export of the JSON and decimal bridge. A value is read out of text and a null is treated as a failure, since every piece of text this fixture decodes is valid.

## Grill Log

- **Q:** Why is a null a failure here? **A:** The inputs are valid by construction, so a null answer means the read went wrong.

## Referenced by

[[00-INDEX]]
