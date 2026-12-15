---
type: module
path: "@root/test-fixtures/lanes/UsesOverlapPairs.pudu"
fidelity: Active
aliases: [Overlap Pairs Fixture]
tags: [module, test, physics]
---
# Overlap Pairs Fixture

Compares [[Runtime Broadphase]] with a brute-force all-pairs reference on 200 pseudo-random
boxes; checks touching, nested and separate boxes, no boxes, and refusals for mismatched counts,
inverted bounds and NaN; then times 10,000 boxes. Run by [[Lanes Gate]].

## Grill Log

- **Q:** Why compare the broadphase with a brute-force reference? **A:** An all-pairs check is the simplest correct answer, so the broadphase's pruning is checked against it on 200 pseudo-random boxes.
- **Q:** Why time 10,000 boxes in the same fixture? **A:** The timing run uses the same input family as the correctness run, so one build reports both correctness and cost.

## Referenced by

[[Lanes Gate]]
