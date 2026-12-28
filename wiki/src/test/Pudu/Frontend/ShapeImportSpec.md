---
type: module
path: "@root/test/Pudu/Frontend/ShapeImportSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, templates, modules]
aliases: [Shape Import Spec]
---

# Shape Import Spec

## Purpose and interface

Exports `shapeImportProperties`, registered in [[Repository Test Runner]].

- `testImportForms` calls an imported function by each form of import, as a value, and without its type argument.
- `testImportedNames` calls functions whose bodies read values, constructors, types, traits and imports of their own module while the importer declares the same names.
- `testExportedReach` covers what an exported function or type may not read, and a parameter that hides it.
- `testImportedTypes` uses an imported type by each form of import, as a record, a sum and an extended record, while the importer declares the names it reads.
- `testImportedShadow` holds that a copy does not warn about names in the importer.
- `testImportedRun` runs `test-fixtures/shapeimport`.

## Grill Log

- **Q:** Why run a program as well as check one? **A:** The checker and the evaluator each find an owner's name, and a qualifier only one of them recognised passed the check and failed when it ran.

## Referenced by

[[src/test/_MOC]] · [[Expand Template]] · [[Template Hygiene]]
