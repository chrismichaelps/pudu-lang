---
type: module
path: "@root/test/Pudu/Frontend/ParserTypeDeclarationSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, type-declaration]
aliases: [Parser Type Declaration Spec]
---

# Parser Type Declaration Spec

## Purpose and interface

Tests for type, trait, and implementation declarations. Each declaration is rendered to a shape string and
checked with exact codes. The spec checks that:

- a record declaration keeps its fields, their types, and the `mut` marker on a field; a trailing comma is admitted
- a sum declaration keeps its variants with tuple payloads or record payloads, with or without a leading `|`
- an alias keeps one type reference, including generic references, function types, and async function types
- generic type declarations keep their parameters and bounds
- a trait keeps its required members (no body) and default members (with a body), and its `where` clause
- an implementation keeps its trait, its target, its type parameters, its `where` clause, and its functions
- recovery: a lower-case type name is refused with E1011, a missing `=` with E1001, and a non-function
  member in a trait with E1052

Exports `parserTypeDeclarationProperties`.

## Grill Log

- **Q:** Why does a trait member without a body count as required rather than as an error? **A:** A trait
  declares a contract, so a function with no body is a requirement an implementation must meet. A body
  makes the member a default that implementations may override.
- **Q:** Why is a sum with one variant written with a leading bar parsed the same as one without? **A:** The
  leading bar is only a visual separator, so the two spellings produce the same declaration and the formatter
  can choose either form without changing the meaning.

## Referenced by

[[00-INDEX]]
