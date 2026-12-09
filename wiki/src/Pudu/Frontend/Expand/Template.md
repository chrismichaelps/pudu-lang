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

## Import-layer deferral

`expandTemplates` is the local pass in the frontend. It runs before the `export template` declarations of imported modules are known, so it first computes the module's import-layer names: selectively imported items (`import Std.Types { Pick }` contributes `Pick`) and `Qualifier.` prefixes for whole-module imports (`import Std.Types.Record as Rec` contributes `Rec.`).

When a declaration's expansion reaches one of those names, the state monad marks it deferred. This check happens in `evalNamedType` and applies only when no local type shadows the name. `deferrable` then rolls back everything that declaration produced (diagnostics, hoisted records, specialized functions), and the declaration stays as written. Dependents defer transitively because the type table keeps the raw definition.

If any declaration was deferred, local `template` declarations and `extends`-generic types and functions are kept in the output so the import pass can apply them. `expandTemplatesWithImports` runs with the imported templates and types and resolves everything. `hasPendingTemplateWork` tells the program pass to run even when the module imports no templates, so a misspelled import still yields its diagnostic.

Specialized `__PuduExt_` function indices start after the ones already in the module (`stHoistedFnBase`), mirroring `__PuduTemplate_` hoisting, so a second pass cannot collide.

Invariant: every template diagnostic is reported exactly once, by the pass that can resolve the declaration.

## Grill Log

- **Q:** Why expand templates before resolution instead of during type checking? **A:** Expanding into standard `RecordDefinition` / `SumDefinition` / `AliasDefinition` guarantees 100% parity across resolution, type checking, ownership, exhaustiveness, module interfaces, the interpreter, and the C11 native backend with zero runtime overhead. _Rejected:_ carrying unexpanded template nodes into Core IR or C11 emission.
- **Q:** Keep `Partial` idempotent? **A:** Yes; `wrapOption` leaves `Option[T]` unchanged so `Partial[Partial[T]] == Partial[T]` across both `Record` and `Sum` variants.
- **Q:** Why did `Pick[User, #{id}] & Seen` report E1070 while `Overwrite` worked? **A:** The local pass evaluated the `&` before the import layer supplied `Pick`, so its operand was an unresolved name; `Overwrite`'s `&` lives inside the imported body. Resolution: defer declarations that reach import-layer names, per declaration, with state rollback. _Rejected:_ deferring whole modules (exported types would leave unexpanded) and patching each operator's fallback (misses `Partial`, which silently dropped its wrapper).

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[ADR-0034-templates-and-extends]] · [[Parser Declaration Template]]
