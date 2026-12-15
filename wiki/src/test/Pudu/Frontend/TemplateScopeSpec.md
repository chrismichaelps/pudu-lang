---
type: module
path: "@root/test/Pudu/Frontend/TemplateScopeSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, template, scope]
aliases: [Template Scope Spec]
---

# Template Scope Spec

## Purpose and interface

Program-level tests for name resolution inside templates and expanded types. Each case compiles a root
module against an in-memory overlay of dependency modules and checks the diagnostic codes. The spec checks that:

- an imported template and the types it names resolve those names where they are declared, not where they
  are used, so a default in a standard module does not depend on the importer's imports
- a record shape that a template nests is named by the declaring module's own record declarations, including
  when the declaration comes after the use
- an inferred alias of a declared record stays an alias with or without template imports present
- an exported template that refers to a private local type is reported E1071 at its declaration; referring
  to an exported type is clean
- `typeof` resolves both a top-level constant and a function name
- a template default parameter may refer to an earlier parameter, and generic records support `only` and
  `without` while a plain alias stays an alias
- the standard types fixture compiles with no diagnostics
- modules whose names differ only in a separator keep their own template names, and dependency qualifiers are
  distinct and read back as their module names

Exports `templateScopeProperties`.

## Grill Log

- **Q:** Why are names in a template resolved at the declaration rather than at the use site? **A:** A
  template exported from one module is used in many others. Resolving at the use site would make the meaning
  depend on what each importer happened to import, so each name is bound where the template is written.
- **Q:** Why must two modules whose names differ only in separators keep separate templates? **A:** The
  generated qualifier joins the dotted name with underscores, so two different names could collapse to one
  identifier. The qualifier is built so that the two forms stay distinct and read back to their original name.

## Referenced by

[[00-INDEX]]
