---
type: module
path: "@root/test/Pudu/Frontend/ParserModuleSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, module-level]
aliases: [Parser Module Spec]
---

# Parser Module Spec

## Purpose and interface

Tests for whole-module parsing and the frontend gate. Each module is rendered as its name, its imports,
and its declarations. The spec checks that:

- a complete module keeps its header, imports with aliases, and each declaration in order, with no diagnostics
- visibility is kept per declaration (`export` or private)
- a source with no module header yields no module and E1001; an empty source yields E1000
- an import written after a declaration is still recorded, and reported with E1034
- `let` and `var` at module scope are each refused once with E1001, and the next declaration still parses
- a reserved declaration keyword (E1039) and a stray closing brace (E1038) are recovered past
- a module containing every admitted declaration form (types, traits, implementations, functions, a
  derive-free declaration set, and a body with loops, conditions, and try and await) parses with no diagnostics
- the frontend exposes a module only when no error was reported; lexical errors still return the tokens

Exports `parserModuleProperties`.

## Grill Log

- **Q:** Why does the frontend withhold the module when there are errors? **A:** Later stages assume a
  module that parsed cleanly, so a partially recovered tree is kept for tooling only. Tokens are still
  returned so editor features keep working on broken files.
- **Q:** Why is an import after a declaration reported but still recorded? **A:** The author's intent is
  visible in the import, so keeping it lets the rest of the module resolve names. The diagnostic tells the
  author where the line should move.

## Referenced by

[[00-INDEX]]
