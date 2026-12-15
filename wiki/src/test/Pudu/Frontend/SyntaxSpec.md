---
type: module
path: "@root/test/Pudu/Frontend/SyntaxSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, syntax]
aliases: [Syntax Spec]
---

# Syntax Spec

## Purpose and interface

Tests for the core syntax-tree helpers. The spec checks that:

- mapping over a located value changes only the value and keeps its span
- two located values merge into one span only when they come from the same source; across sources the
  merge is absent
- a module name rebuilds its dotted text from its non-empty segments
- a module tree keeps an explicit invalid declaration, so recovery is visible in the tree and not dropped

Exports `syntaxProperties`.

## Grill Log

- **Q:** Why does a span merge refuse values from different sources? **A:** A span is an offset into one
  file. Joining offsets from two files would produce a range that points at text in neither, so the merge
  returns nothing and the caller must handle the mismatch.
- **Q:** Why keep an invalid declaration in the tree instead of removing it? **A:** Later stages report
  against the tree, and an explicit marker lets them see where recovery happened without re-deriving it
  from the diagnostics.

## Referenced by

[[00-INDEX]]
