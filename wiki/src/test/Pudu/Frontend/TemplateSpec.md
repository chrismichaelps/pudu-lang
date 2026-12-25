---
type: module
path: "@root/test/Pudu/Frontend/TemplateSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, template, lsp]
aliases: [Template Spec]
---

# Template Spec

## Purpose and interface

End-to-end tests for template types, covering the compiler and the language server. The spec checks that:

- record `extends` flattens multi-level chains and refuses a colliding field or a non-record base (E1070)
- `only` and `without` project record fields, and a key that names no field is refused (E1071)
- the built-in templates (partial, deep optional, deep required, optional and required subsets, omission of
  never fields, deep omit and pick, return type, parameter types) compile, and a return type on a non-function
  is refused (E1073)
- user templates compose `extends`, `infer`, and comprehensions; a type that violates a template's bound is E1072
- algebra invariants: partial of a custom sum is idempotent, recursive optional types terminate, a mutable
  bound accepts only a mutable field, and a repeated `infer` variable must agree
- generic functions and types take `extends` bounds, defaults, and generalised `infer`, and the readonly,
  mutable, field, intersection, and typeof forms compile
- the standard types modules import and expand across modules with no diagnostics
- imported template results compose with `&` and with local templates
- the server types modules expand component, form, HTML, and route types
- a `ServerLimits[Server.Server]` value states `connections`
- the language server gives semantic tokens, completions, and hovers for template declarations with the
  expanded shapes, and shows no synthetic internal names
- a stress hover over every type in the standard types fixture returns a value for each one, never a leaked
  internal name, and shows the expected expanded shapes

Exports `templateProperties`.

## Grill Log

- **Q:** Why is a hover over an expanded type shown with its structure rather than the template name?
  **A:** A reader of a use site needs the fields to check their code, and the template name hides them. The
  hover shows the expanded record so the author sees what the value must contain.
- **Q:** Why must hovers and completions never show internal names? **A:** The internal names are an
  implementation detail of expansion. Exposing them would give the author identifiers they cannot write, so
  the language server maps every expanded type back to the name the author wrote.

## Referenced by

[[00-INDEX]]
