---
type: module
path: "@root/test-fixtures/stdlib/UsesTree.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Tree]
---

# Uses Tree

## Purpose and interface

What a hierarchy promises: the counting rules, the three traversal orders, the transformations, and what search answers when there is nothing to find.

The cases weighted here are the ones a hand-written hierarchy gets wrong: a leaf counted as height zero, a traversal that loses child order, a prune that promotes the children of a node it removed, and a search that cannot tell "found at the root" from "not found".

Each check answers 1, so the total names how many held.

Imports:

- `import Std.Tree as Tree`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A leaf is a node, not an absence.

## Referenced by

[[Std Tree]]
