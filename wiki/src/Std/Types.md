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
- Record: `Pick`, `Omit`, `Merge`, `Merge3`, `Overwrite`, `Split`, `Patch`, `DeepPatch`, `OptionalKeys`, `RequiredKeys`, `Compact`, `At`, `MapTo`, `Staging`, `Committed`, `PublicView`, `FormErrors`, `BoolFlags`
- Function: `FnParams`, `FnReturn`, `FnUnwrapAsync`, `FnReturnOk`, `FnReturnErr`, `FnFirstArg`, `FnSecondArg`
- Tuple & Array: `Head2`, `Last2`, `Head3`, `Mid3`, `Last3`, `Swap`, `Prepend`, `Append`, `ArrayElem`, `FlattenArray`
- Union & Option: `NonNullable`, `Nullable`, `PartialSum`, `UnwrapResult`, `UnwrapTask`, `FallbackIfNever`
- Logic: `IfExtends`, `SamePair`, `OwnerOf`, `Identity`

## Governance

- Pure compile-time: every template erases completely into standard nominal records, sums, or type aliases before resolution and C11 lowering.
- Sound by construction: never introduces an `any` escape hatch; unknown keys fail with `E1071`, collisions fail with `E1070`, and violated `extends` bounds fail with `E1072`.
- All declarations use multi-line `template` blocks for maintainability and pass `pudu fmt --check`.

## Grill Log

- **Q:** Should `Std.Types` live as one giant file or domain submodules plus a facade? **A:** Domain submodules (`Std.Types.{Record,Function,Tuple,Union,Logic}`) keep every file concise (< 200 lines) while `Std.Types` exposes the everyday API in a single import. _Rejected:_ a single 600-line monolith.
- **Q:** Why omit `IsAny` and Peano-tuple arithmetic? **A:** Pudu rejects unsound `any` by design, and numeric computation belongs in value/comptime expressions rather than unary tuple recursion.

## Referenced by

[[Std Types Record]] · [[Std Types Function]] · [[Std Types Tuple]] · [[Std Types Union]] · [[Std Types Logic]] · [[ADR-0034-templates-and-extends]]
