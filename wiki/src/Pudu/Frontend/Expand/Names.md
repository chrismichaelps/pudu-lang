---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Expand/Names.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, expand, hygiene]
aliases: [Expand Names]
---

# Expand Names

## Purpose

Answer which names a type or a function reads from around it, and replace them.

## Interface

- `traverseFunctionNames` gives each free name of a function to a step and puts the answer in its place. The caller chooses the effect, so the same traversal replaces names, collects them and finds the modules they reach.
- `freeNames` lists them in source order, as `FreeName` with the position kind, the span and the written path.
- `traverseDeclarationNames` and `declarationFreeNames` are the same pair for a type declaration: its bounds, its base and the types of its fields and variants.
- `NameUse` says where a name stands: a value, a type or a macro call. A value position also reads the type that owns a constructor or a static member.
- `traverseTypeNames` does the same for one type, and `typeBinders` lists what a type binds itself.

## Invariants

- A name is free where no parameter, pattern, statement or type parameter around it binds it. [[Syntax Rewrite]] says what each binding covers.
- A member of a bare name is read with that name, because a module and a type may be called alike.
- A record field written alone, `{limit}`, reads the value of its own name. A replacement spells the field and the value apart.
- A path that is not replaced keeps its form and its spans.

## Grill Log

- **Q:** Why one traversal instead of a rewrite and a collection? **A:** The type part had both, written separately, and a form added to one could be missing from the other. With the effect chosen by the caller there is one statement of what is free.
- **Q:** Why follow scope exactly rather than hide a name in the whole form that binds it? **A:** In `let shout = shout(x)` the call reads the outer `shout`. That replacing exactly the free names keeps a function's value, and that the coarser rule does not, was stated and proved apart from this repository.
- **Q:** Why does a type declaration treat every name its types bind as bound throughout it? **A:** An `infer` name or a comprehension key is written once and read near by, and a declaration that also reads an outer type of that name is not one a reader could follow.

## Referenced by

[[Template Hygiene]] · [[Expand Template]] · [[src/Pudu/Frontend/_MOC]]
