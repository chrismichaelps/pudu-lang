---
type: module
path: "@root/src/Pudu/Frontend/Parser/Declaration/Template.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.65
depth_status: MEDIUM
tags: [module, medium, parser]
aliases: [Parser Declaration Template]
---

# Parser Declaration Template

## Purpose

Parse top-level `template Name[params] { body }` declarations, including `extends` parameter guards, key-set parameters, `match T { ... }` type dispatch, and `{ for K in keyof T => ... }` comprehensions.

## Interface

```haskell
parseTemplate :: [Located Attribute] -> Visibility -> Parser (Located Declaration)
```

## Governance

- `template` is recognized contextually at top-level declaration start (`Identifier "template"`), preserving backward compatibility with existing value identifiers.
- Template parameters support optional `extends` bounds (`T extends { id: Int }`, `F extends fn(.._) -> infer R`) using [[Parser Type]].
- Every recursive loop obeys [[Parser State]]'s shared nesting budget and requires token progress.
- A `match` arm's type name is read with `expectUpperIdentifier`, so a lowercase name is rejected (`E1011`). `_` is accepted in the same position and names nothing.

## Grill Log

- **Q:** Reuse `parseTypeSyntax` for template bodies? **A:** Yes, plus a dedicated `match T { case ... => ... }` form at template-body level so `template` bodies share the exact same type algebra (`only`, `without`, `extends ? :`, `{ for K in keyof T => ... }`) usable in `type X = ...`.

## Referenced by

[[src/Pudu/Frontend/Parser/_MOC]] · [[ADR-0034-templates-and-extends]] · [[Expand Template]]
