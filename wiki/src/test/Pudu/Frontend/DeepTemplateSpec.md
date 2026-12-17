---
type: module
path: "@root/test/Pudu/Frontend/DeepTemplateSpec.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, frontend, template]
aliases: [Deep Template Spec]
---

# Deep Template Spec

## Purpose

Exercise the built-in `DeepOptional` and `DeepRequired` templates through
compilation: they reach records inside array fields, wrap each `Option` field
once, and undo each other on a type with no `Option` field.

## Interface

```haskell
deepTemplateProperties :: [(String, IO Property)]
```

## Contract and coverage

- A program reading `DeepOptional[Bag]`, `DeepOptional[DeepOptional[Bag]]`,
  `DeepRequired[Bag]` and `DeepRequired[DeepOptional[Plain]]` fields at their
  expected types checks with no diagnostics.
- Reading an array field's element as the unchanged `Item` reports E3001,
  because `DeepOptional` makes that element's fields optional.
- Reading an `Option` field as `Option[Option[Str]]` reports E3001, because the
  field is wrapped once.
- "deep templates stop at a record that contains itself": `DeepOptional[Menu]`
  and `DeepRequired` on a self-referencing `Node` leave the back-reference as
  written instead of expanding it again.
- "deep templates reach records inside Option, Array and tuples for all four templates":
  `DeepOptional`, `DeepRequired`, `DeepReadonly` and `DeepMutable` reach records
  held in `Option`, `Array` and tuple fields, and the cycle guard still applies. Refs #1168.
- a generated record shape appears in diagnostics as its fields, nested shapes included, and no generated name reaches a diagnostic. Refs #1173.

## Algorithm

The property compiles three small modules sharing one prelude that declares
`Item`, `Bag`, `Plain` and the shapes the templates generate. Each compilation
collects the diagnostic codes of its result, and the property compares those
code lists against the expected values.

## Linkage

- **Requires:** [[Expand Template]], [[Compiler Pipeline]], the diagnostic code accessors,
  and the compile entry point `runCompile`.
- **Consumed by:** [[Repository Test Runner]] through `deepTemplateProperties`.

## Negative Logic

- No snapshot acceptance: the property compares exact diagnostic code lists.
- No success claim from a module that failed to parse; the accepting program
  must produce an empty diagnostic list.

## Grill Log

- **Q:** Why does the spec check the unchanged `Item` element as a failure? **A:**
  An element left untouched would let `DeepOptional[{ items: Array[Item] }]` and
  `DeepOptional[Array[Item]]` disagree, so the negative case pins the behavior
  that the element is reached. Refs #1157. _Rejected:_ checking only the
  positive round trip, which passes when array elements are skipped.
- **Q:** Why are the `Option` double wrap and the round trip checked in the same
  property? **A:** They share the prelude and the same field paths, and a
  single `once` property keeps the three compilations together. Refs #1157.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Expand Template]]
