---
type: decision
status: ACCEPTED
date: 2026-12-08
tags: [decision, language, templates, generics, extends]
aliases: [ADR-0034, Templates and Extends, "ADR-0034 Compile-Time Type Templates, `extends`, `infer`, and Record Algebra"]
---

# ADR-0034: Compile-Time Type Templates, `extends`, `infer`, and Record Algebra

## Context

Pudu's nominal `type` declarations (`record`, `sum`, `alias`) keep runtime representation simple and C11 emission predictable, but deriving related record shapes (such as `PublicUser`, `UserSummary`, `UserPatch`, `DeepOptional[User]`, or `ReturnType[F]`) previously required hand-duplicating every field across separate declarations.

At the same time, a distributive conditional/mapped type language would introduce exponential union-distribution blowups, unsound mutable covariance, typo-prone `Omit`, and cryptic type-level syntax disconnected from ordinary Pudu code.

## Decision

Introduce a pure, terminating, compile-time **template and record-algebra layer** that expands before name resolution into ordinary Pudu `RecordDefinition`, `SumDefinition`, and `AliasDefinition` nodes:

1. **Flat Record Extension (`type User extends Entity = { ... }`):**
   - Copies all fields from `Entity` followed by `User`'s fields into a single flat nominal record.
   - Rejects duplicate/colliding field names at compile time (`E1070`) rather than silently merging or producing `Never`.
2. **Checked Record Subtraction & Projection (`T without { a, b }`, `T only { a, b }`):**
   - Validates every named key against `T`'s declared fields, reporting unknown keys with `E1071`.
3. **Top-Level `template` Declarations (`export? template Name[params] { body }`):**
   - Pure, compile-time-only type transformers guarded by optional `extends` bounds (`T extends { id: Int }`, `F extends fn(.._) -> infer R`).
   - Enforces `extends` guards before evaluating the body (`E1072`), with **mutability invariance** (`mut` field requirements demand an actual `mut` field of exact type; immutable requirements accept either `mut` or immutable fields).
   - Supports `T extends Pattern ? Then : Else` conditional types, linear-time `infer U` / constrained `infer U extends Bound` / repeated `infer` consistency, `{ for K in keyof T => K: TypeExpr }` comprehensions, and `match T { case Record(...) => ... case Sum(...) => ... }`.
   - Memoized (`O(1)` repeat hits), fuel-bounded, and cycle-safe on self-referential nominal types.
4. **Built-In Standard Templates:**
   - `Partial[T]` (idempotent across both `Record` and `Sum` variants — never `Option[Option[T]]`), `DeepOptional[T]`, `DeepRequired[T]`, `OmitNever[T]`, `DeepOmit[T, #{...}]`, `DeepPick[T, #{...}]`, `ReturnType[F]` (handling sync `fn`, `async fn` → `Task[R]`, `unsafe fn`, and diverging `Never`), `Params[F]`, and `WrapOption[T]`.
5. **Zero Runtime Overhead:**
   - Every `template` declaration and algebraic type expression vanishes during `Pudu.Frontend.Expand`, so resolution, type checking, ownership, exhaustiveness, module interfaces, the interpreter, and the C11 backend all operate on standard flat Pudu records, sums, and aliases.

## Grill Log

- **Q:** Should `template`, `extends`, `infer`, `only`, `without`, `keyof` become reserved keywords? **A:** No; parse them contextually in declaration/type positions. _Rationale:_ preserves 100% source compatibility with existing Pudu code and stdlib identifiers. _Rejected:_ reserving six new keywords globally.
- **Q:** Should `Partial[T]` wrap an already-optional field into `Option[Option[T]]`? **A:** No; `Partial` is idempotent (`Partial[Partial[T]] == Partial[T]`) and applies to both `Record` fields and `Sum` named-field variants. _Rationale:_ double-wrapping breaks ergonomic draft/patch composition.
- **Q:** Where does template expansion run? **A:** In `Pudu.Frontend.Expand` (via `Pudu.Frontend.Expand.Template`) right after macro expansion and before resolution. _Rationale:_ every downstream phase — resolution, typing, ownership, interfaces, interpreter, and native C11 codegen — gets full parity automatically with zero runtime overhead.

## Referenced by

[[decisions/_MOC]] · [[grammar/pudu]] · [[Parser Declaration Template]] · [[Expand Template]]
