---
type: module
path: "@root/test/Pudu/Frontend/ParserImportSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, import]
aliases: [Parser Import Spec]
---

# Parser Import Spec

## Purpose and interface

Tests for import declarations. Each import is rendered as its module path, its alias, and its selected names,
and the invalid cases are checked against exact codes and offsets. The spec checks that:

- a bare import, an aliased import, and an import with a selection list keep each part, and the span of a
  selection runs to its closing brace
- a lower-case alias is refused with E1011, a missing alias name with E1000, an empty selection with E1030,
  and an alias combined with a selection with E1031, each at the offset of the offending token
- a selection missing its closing brace is reported with E1000 and recovers at end of input
- a selection of hundreds of names reports the shared nesting budget once with E1099, at its offset
- a long run of import statements reports the budget once, and stops where the budget ends

Exports `parserImportProperties`.

## Grill Log

- **Q:** Why is an alias and a selection together an error rather than both being kept? **A:** An alias names
  the whole module and a selection names parts of it, and the two together have no single meaning, so the
  parser refuses the combination at the second suffix.
- **Q:** Why is the budget diagnostic placed at a fixed offset? **A:** The offset is the first token past the
  budget, so the report points at the place the limit was reached rather than at the start of the statement.

## Referenced by

[[00-INDEX]]
