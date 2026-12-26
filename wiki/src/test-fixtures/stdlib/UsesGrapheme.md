---
type: module
path: "@root/test-fixtures/stdlib/UsesGrapheme.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text]
aliases: [Uses Grapheme]
---

# Uses Grapheme

## Purpose and interface

Checks [[Std Text Grapheme]] and the functions of [[Std Fmt]] and [[Std Term]] that measure and cut text by columns. `main` returns a number built from four counts of wrong answers, `measured() * 1000 + cut() * 100 + placed() * 10 + tables()`, and each part must be zero.

The checks cover:

- `measured`: the width and the count of characters for each text in a table of texts with known answers, which includes combining marks, joiners, flags, keycaps and emoji presentation selectors.
- `cut`: a start of a text is whole, within its limit, and the longest one that is.
- `placed`: placed text takes the width asked for, or its own width when that is more.
- `tables`: columns of a table, truncation with a filler, and `visibleLength` with an escape sequence in the text.

## Algorithm and invariants

- `fitting` keeps a cluster whole or leaves it out, so its answer is never wider than the limit.
- A cluster of no columns fits any limit from zero on. So `fitting(text, width(text))` is `text` for every text in the table, including one that is a mark with nothing under it.
- A negative limit answers the empty text.

## Failures and negative logic

A wrong answer adds one to its part, and the spec fails on a non-zero total. A text the checker rejects fails before `main` runs.

## Grill Log

- **Q:** Why zero columns for a limit of zero, when a cluster of no columns is in the text? **A:** A zero-width cluster must survive a cut that asks for the whole width, or `fitting(text, width(text))` would drop a mark that the text holds. The check `limit >= columns` in `cut` relies on it. Resolved 2026-12-25, refs #1407.
- **Q:** Why one number for four parts? **A:** The spec reports one value, and each part is a power of ten apart, so the number names the part that failed. _Rejected:_ four separate `main`s, which would need four spec entries.

## Referenced by

[[Std Text Grapheme]] · [[Std Fmt]] · [[Std Term]] · [[Uses Grapheme Cases]]
