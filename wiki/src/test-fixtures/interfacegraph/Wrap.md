---
type: module
path: "@root/test-fixtures/interfacegraph/Wrap.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports, cycle]
aliases: [Interface Graph Wrap]
grammar: "[[grammar/pudu]]"
---

# Interface Graph Wrap

## Purpose and interface

Wrapper side of the cycle fixture. It imports the `Node` type from [[Interface Graph Node]] and exports
the record `Wrap` holding one `node`, plus the functions `wrap` and `unwrap`. Together with
[[Interface Graph Node]] it forms the module cycle used by [[Interface Graph Cycle]].

## Grill Log

- **Q:** Why does `Wrap` hold a whole `Node` rather than its label? **A:** Holding the node keeps the
  parent link recursive, so `depth` can walk the chain through the wrapper.

## Referenced by

[[Interface Graph Node]] · [[Interface Graph Cycle]] · [[Testing]]
