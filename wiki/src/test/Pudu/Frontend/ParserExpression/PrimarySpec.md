---
type: module
path: "@root/test/Pudu/Frontend/ParserExpression/PrimarySpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, expression, primary]
aliases: [Parser Expression Primary Spec]
---

# Parser Expression Primary Spec

## Purpose and interface

Tests for primary expressions and postfix forms: literals, function literals in both spellings, ranges,
type arguments, calls and members, indexing, propagation, await, tuples, record constructions, and Set
literals. The spec checks that:

- each literal kind maps to its expression node
- a function literal parses with an arrow or a block body, with zero, one, or several parameters, as an
  async form, and as an ordinary argument; a missing body is E1032
- the short function literal `|x| body` builds the same node as the long form, and a bar between two values
  still joins them as a binary operator
- a range may name either end, both, or neither; a bracket ends a range with no upper end, and a range
  cannot be chained (E1062) nor take an inclusive form with no upper end (E1063)
- a capitalised name before a call with bracketed types is a type application, while an index by a literal or
  a variable stays an index
- several indices in one bracket are one indexing, distinct from repeated indexing; a trailing comma after an
  index is refused with E1040
- tuples, grouping, record constructions with shorthand fields, qualified record names, and Set literals with
  trailing commas keep their written members and order

Exports `primaryProperties` and the named primary tests.

## Grill Log

- **Q:** Why do the short and long function literals render identically? **A:** They build the same node, and
  the parser does not record which spelling was written. The shape check asserts this equivalence so a later
  change cannot make one spelling diverge.
- **Q:** Why is a Set literal's written order kept? **A:** The REPL outline shows the members as the author
  wrote them, so the test checks the outline text against the source order rather than a sorted form.

## Referenced by

[[00-INDEX]]
