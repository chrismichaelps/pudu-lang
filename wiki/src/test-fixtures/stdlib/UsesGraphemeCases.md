---
type: module
path: "@root/test-fixtures/stdlib/UsesGraphemeCases.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text, generated]
aliases: [Uses Grapheme Cases]
---

# Uses Grapheme Cases

## Purpose and interface

Generated test program for the cluster boundaries of [[Std Text Grapheme]]. `CASES` holds every case of the published test file for cluster breaks, each written with `|` at the boundaries. `main` splits each case at its boundaries, joins it back into one text, and counts the cases where [[Std Text Grapheme]] `clusters` or `count` disagree with the split.

The file is written by `unicode-tables.py cases DATA`, which reads the published test file from the directory it is given and writes this program. It is not edited by hand. See [[Unicode Tables]].

## Algorithm and invariants

- Each case is taken as the expected clusters. Its text is those clusters joined, so the check does not depend on how the boundaries were written.
- The count of clusters is the number of pieces of the split.
- A case with no boundary is one cluster.

## Failures and negative logic

A case that disagrees adds one to `wrong`, and `main` returns it, which must be zero. The file is regenerated rather than repaired, so a wrong case is fixed in the tables or in the generator.

## Grill Log

- **Q:** Why generate the cases instead of writing them? **A:** The published file holds a long list of cases, and copying them by hand would drop or alter some. The generator reads the same file each time, so the program and the source agree. _Rejected:_ a hand-written subset, which is the form the project does not accept for tables.
- **Q:** Why compare the count as well as the clusters? **A:** Two answers can agree on the clusters and still disagree on how many there are, if `count` and `clusters` are computed by different passes. Both are checked. Resolved 2026-12-25, refs #1407.

## Referenced by

[[Std Text Grapheme]] · [[Unicode Tables]] · [[Uses Grapheme]]
