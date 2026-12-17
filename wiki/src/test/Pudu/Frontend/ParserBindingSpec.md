---
type: module
path: "@root/test/Pudu/Frontend/ParserBindingSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, binding]
aliases: [Parser Binding Spec]
---

# Parser Binding Spec

## Purpose and interface

Tests for the parsing of `const` declarations at module level and `let`, `var`, and `const` bindings
inside blocks. Each case renders the parsed declaration to a compact shape string and checks it with the
exact diagnostic codes and offsets. The spec checks that:

- a module-level `const` keeps its visibility, its optional type, and its value
- module scope admits only `const`, so `let` and `var` there are refused with E1001 at the keyword
- local bindings map `let` to immutable, `var` to mutable, and `const` to compile-time bindings
- names follow exact name classes: locals must start lowercase or with an underscore, discard names are
  refused, and constants must be upper-case with digits allowed; a name error does not cascade into
  later diagnostics
- a missing `=` is reported once and the value token is left for the next parse
- a missing initializer is reported with E1040 and recovers at end of input
- a keyword not admitted in a binding position is reported and skipped
- an oversized initializer reports the shared nesting budget once, and the binding node still survives

Exports `parserBindingProperties`.

## Grill Log

- **Q:** Why is `let` at module scope refused rather than accepted as a constant? **A:** Module scope holds
  only compile-time declarations, so a runtime binding there would have no evaluation point. The refusal
  names the keyword and the declaration still advances, so the rest of the module parses.
- **Q:** Why does a missing `=` leave the value token unconsumed? **A:** The value is the next statement's
  subject in a bad edit, and consuming it would hide it from the following parse. The diagnostic points
  at the gap and the value survives for recovery.

## Referenced by

[[00-INDEX]]
