---
type: module
path: "@root/lib/Std/Types/Record.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.78
depth_status: DEEP
tags: [module, std, types, template]
aliases: [Std Types Record]
---

# Std Types Record

## Purpose

Compile-time record algebra templates for projection, subtraction, collision-free intersection, overwriting, splitting, mutability transitions, partial/required lifting, DTO pipelines, and domain mixins.

## Interface

Exports `Pick`, `Omit`, `Merge`, `Merge3`, `Merge4`, `Optional`, `OptionalKeys`, `Required`, `RequiredKeys`, `ReadonlyFields`, `MutableFields`, `DeepOpt`, `DeepReq`, `DeepOmitKeys`, `DeepPickKeys`, `Compact`, `At`, `Patch`, `DeepPatch`, `MapTo`, `NullableFields`, `NonNullableFields`, `Overwrite`, `Split`, `FormErrors`, `BoolFlags`, `Staging`, `Committed`, `PublicView`, `CreateDto`, `UpdateDto`, `SoftDeletable`, `Versioned`, `TenantScoped`, `SetOptional`, `SetRequired`, `SetReadonlyFields`, `SetMutableFields`, `ReadonlyDeep`, `WritableDeep`, `Simplify`, `PickByType`, `OmitByType`, `OptionalFieldsOnly`, `RequiredFieldsOnly`, `MutFieldsOnly`, `ImmutableFieldsOnly`, `SoA`, `ResultFields`, `TaskFields`, `PrefixRecordKeys`, `SuffixRecordKeys`, `SnakeCaseKeys`, `CamelCaseKeys`, `PackedLayout`.

## Governance

- Every key-set operation validates keys against the target record (`E1071` on typos).
- Every merge/intersection rejects colliding field names (`E1070`).
- `Overwrite[T, K, R]` removes `K` before merging `R` so intentional type replacement is explicit and collision-free.
- `Split[T, K]` partitions `T` into `{ kept: T only K, rest: T without K }`. Its doc comment says to declare `type Kept = Pick[T, K]` and `type Rest = Omit[T, K]` so that the declarations name the two nested parts ([[Expand Template]]).
- `Simplify[T]` is documented as returning `T` unchanged.
- `NonNullableFields[T]` is `{ for K in keyof T => K: UnwrapOption[T[K], T[K]] }`: it removes one `Option` from every field, keeps `mut`, and leaves a field that is not an `Option` unchanged. It undoes `NullableFields`.
- Hygienic imports: this module names the standard modules it uses through its own imports ([[Template Hygiene]]).

## Grill Log

- **Q:** Why name `ReadonlyFields`/`MutableFields`/`DeepOpt`/`DeepReq` distinctly from the compiler built-ins `Readonly`/`Mutable`/`DeepOptional`/`DeepRequired`? **A:** Avoids shadowing compiler built-in template names while still exposing uniform `Std.Types.Record` wrappers.
- **Q:** Why remove exactly one `Option`? **A:** It is the inverse of `NullableFields`, which adds exactly one, so `NonNullableFields[NullableFields[T]]` is `T`. Refs #1161.
- **Q:** Does `ReadonlyDeep` reach records held in arrays and options? **A:** Yes; `DeepReadonly` and `DeepMutable` walk records inside tuples, `Array[...]` and `Option[...]` as well as nested record fields. Refs #1168.

## Referenced by

[[Std Types]] · [[ADR-0034-templates-and-extends]]
