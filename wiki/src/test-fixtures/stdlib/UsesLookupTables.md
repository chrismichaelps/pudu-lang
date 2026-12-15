---
type: module
path: "@root/test-fixtures/stdlib/UsesLookupTables.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, tables]
aliases: [Uses Lookup Tables]
---

# Uses Lookup Tables

## Purpose and interface

Checks the five lookup tables in the standard library at their first entry, last entry, a middle entry and the default answered for an unlisted key. Each table was once a nested conditional and is now a flat match, so a mistranscribed entry would show here.

## Grill Log

- **Q:** Why check the default and the ends? **A:** Those are the cases where a mistranscribed table shows.

## Referenced by

[[00-INDEX]]
