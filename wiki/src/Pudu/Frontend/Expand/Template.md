---
type: module
path: "@root/src/Pudu/Frontend/Expand/Template.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.78
depth_status: DEEP
tags: [module, deep, expand]
aliases: [Expand Template]
---

# Expand Template

## Purpose

Evaluate compile-time `template` declarations (with optional default parameters), `type B extends A = { ... }` flat record extensions, versatile `extends` bounds on generic functions and types (`fn f[T extends ...]`, `fn f[A, B extends A]`, telescopic `fn f[A, B extends { owner: A }]`, `type Box[T extends ...]`), `T without { ... }`, `T only { ... }`, `A & B` record intersection, `typeof`, `T extends P ? A : B` conditional types with generalized `infer` / constrained `infer` / repeated `infer`, `{ for K in keyof T => ... }` comprehensions, and built-in standard templates (`Partial`, `DeepOptional`, `DeepRequired`, `MakeOptional`, `MakeRequired`, `Readonly`, `Mutable`, `FieldOf`, `Merge`, `OmitNever`, `DeepOmit`, `DeepPick`, `ReturnType`, `Params`, `WrapOption`) into standard Pudu `RecordDefinition`, `SumDefinition`, `AliasDefinition`, and monomorphic `FunctionDeclaration` nodes before name resolution.

## Interface

```haskell
collectExportedTemplates :: Module -> Map Text Template
collectExportedTypes :: Module -> Map Text TypeDeclarationValue
qualifyTypeDecl :: Text -> Set Text -> TypeDeclarationValue -> TypeDeclarationValue
expandTemplates :: Module -> (Module, [Diagnostic])
expandTemplatesWith :: Map Text Template -> Module -> (Module, [Diagnostic])
expandTemplatesWithImports :: Map Text Template -> Map Text TypeDeclarationValue -> Module -> (Module, [Diagnostic])
```

## Governance

- **Memoized and fuel-bounded:** Template instantiations are cached by `(name, args)` in a strict `Map` and bounded by `templateExpansionLimit = 64` so evaluation is linear and always terminates.
- **Cycle-safe:** Active recursive type names are tracked in a `Set Text`; self-references inside `DeepOptional` / `DeepRequired` stay intact rather than looping infinitely.
- **Mutability invariance:** `extends` checks treat `mut` field requirements as invariant (requiring an actual `mut` field of exact type) and immutable requirements as covariant.
- **Checked keys & collisions:** `extends` rejects colliding fields (`E1070`); `only`/`without` reject unknown keys (`E1071`); unsatisfied `template` `extends` guards report `E1072` at the call site; invalid `ReturnType`/`Params` targets report `E1073`.
- **Clean stripping:** After expansion, `TemplateDeclaration` nodes are removed from `moduleDeclarations` so every downstream phase sees only standard Pudu declarations.

## Grill Log

- **Q:** Why expand templates before resolution instead of during type checking? **A:** Expanding into standard `RecordDefinition` / `SumDefinition` / `AliasDefinition` guarantees 100% parity across resolution, type checking, ownership, exhaustiveness, module interfaces, the interpreter, and the C11 native backend with zero runtime overhead. _Rejected:_ carrying unexpanded template nodes into Core IR or C11 emission.
- **Q:** Keep `Partial` idempotent? **A:** Yes; `wrapOption` leaves `Option[T]` unchanged so `Partial[Partial[T]] == Partial[T]` across both `Record` and `Sum` variants.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[ADR-0034-templates-and-extends]] · [[Parser Declaration Template]]
