---
type: module
path: "@root/website/playground/examples/06-words.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Words]
---

# Playground Example Words

## Purpose and interface

Counts word frequency in a constant passage. `counted` borrows the word array, folds it into a
`Map[Str, Int]` by reinserting each count, and `main` sorts the map entries with `List.sortBy`,
ordering by count descending and then by word ascending, and prints the five most frequent.

## Grill Log

- **Q:** Why is the tie-break on the word? **A:** Words with equal counts would otherwise come out in
  map order, which the example does not promise; the secondary key makes the printed ranking
  deterministic.

## Referenced by

website/playground/examples/05-text · website/playground/examples/07-collections
