---
type: module
path: "@root/lib/Std/Types.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.78
depth_status: DEEP
tags: [module, std, types, template]
aliases: [Std Types]
---

# Std Types

## Purpose

Top-level facade for Pudu's compile-time type algebra standard library. Provides the core record, function, tuple, union/option, and logic templates under `Std.Types`, while specialized submodules live in [[Std Types Record]], [[Std Types Function]], [[Std Types Tuple]], [[Std Types Union]], and [[Std Types Logic]].

## Interface

Exports compile-time `export template` declarations expanded before resolution (zero runtime footprint):
- Record: `Pick`, `Omit`, `Merge`, `Merge3`, `Overwrite`, `Split`, `Patch`, `DeepPatch`, `OptionalKeys`, `RequiredKeys`, `MutableKeys`, `ReadonlyKeys`, `Compact`, `At`, `MapTo`, `Staging`, `Committed`, `PublicView`, `FormErrors`, `BoolFlags`, `PickByType`, `OmitByType`, `NullableFields`, `NonNullableFields`
- Function: `FnParams`, `FnReturn`, `FnUnwrapAsync`, `FnReturnOk`, `FnReturnErr`, `FnReturnSome`, `FnAsyncReturnOk`, `FnAsyncReturnErr`, `FnFirstArg`, `FnSecondArg`
- Tuple & Array: `Head2`, `Last2`, `Head3`, `Mid3`, `Last3`, `Swap`, `Prepend`, `Append`, `ArrayElem`, `FlattenArray`, `Concat`, `Zip`
- Union & Option: `NonNullable`, `Nullable`, `PartialSum`, `UnwrapResult`, `UnwrapTask`, `FallbackIfNever`, `UnwrapOption`, `PickVariants`, `OmitVariants`, `PayloadOf`
- Logic: `IfExtends`, `SamePair`, `OwnerOf`, `Identity`, `Envelope`
- Web, Ui, and Concurrent: specialized templates are documented in [[Std Types Web]], [[Std Types Ui]], and [[Std Types Concurrent]].

## Governance

- Pure compile-time: every template erases completely into standard nominal records, sums, or type aliases before resolution and C11 lowering.
- Hygienic imports: each template names the standard modules it uses through its own imports, and an importer needs no import under a fixed alias. Exported names resolve in their declaring module ([[Template Hygiene]]).
- Nested parts are named by their declarations. A template that nests a record shape reuses a record declaration of the same shape when one exists, so `Split`, `FormState`, `TypedRoute`, and `Envelope` name the parts they contain ([[Expand Template]]).
- `Simplify` is documented as returning `T` unchanged.
- Sound by construction: never introduces an `any` escape hatch; unknown keys fail with `E1071`, collisions fail with `E1070`, and violated `extends` bounds fail with `E1072`.
- All declarations use multi-line `template` blocks for maintainability and pass `pudu fmt --check`.

## Grill Log

- **Q:** Should `Std.Types` live as one giant file or domain submodules plus a facade? **A:** Domain submodules (`Std.Types.{Record,Function,Tuple,Union,Logic}`) keep every file concise (< 200 lines) while `Std.Types` exposes the everyday API in a single import. _Rejected:_ a single 600-line monolith.
- **Q:** Why widen the facade? **A:** These are everyday members of the specialised modules; one import of `Std.Types` should cover common work. Function templates keep the `Fn` prefix used by the facade's other function members. Refs #1161.
- **Q:** Why do `FnFirstArg` and `FnSecondArg` match function types instead of `Params[F]`? **A:** `Params[F]` is one type for one parameter and a tuple for several, so a single tuple parameter would read as several parameters. Refs #1166.
- **Q:** Why omit `IsAny` and Peano-tuple arithmetic? **A:** Pudu rejects unsound `any` by design, and numeric computation belongs in value/comptime expressions rather than unary tuple recursion.

## Referenced by

[[Std Types Record]] · [[Std Types Function]] · [[Std Types Tuple]] · [[Std Types Union]] · [[Std Types Logic]] · [[Std Types Concurrent]] · [[ADR-0034-templates-and-extends]]
