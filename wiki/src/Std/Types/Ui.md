---
type: module
path: "@root/lib/Std/Types/Ui.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.78
depth_status: DEEP
tags: [module, std, types, template, ui]
aliases: [Std Types Ui]
---

# Std Types Ui

## Purpose

Compile-time UI component, props composition, event handler introspection, controlled/uncontrolled input, form state, and async view state templates.

## Interface

Exports `ComponentState`, `ComponentEvent`, `ComponentViewFn`, `ComponentUpdateFn`, `ComponentProps`, `ComponentView`, `PropsWithChildren`, `PropsWithSlot`, `PropsWithAttributes`, `PropsWithPath`, `PropsWithStyle`, `PropsWithout`, `PolymorphicProps`, `EventHandler`, `AsyncEventHandler`, `EventPayload`, `ControlledValue`, `UncontrolledValue`, `FormState`, `FieldErrorMap`, `FieldFlagMap`, `AsyncViewState`, `StatePatch`, `SelectorOutput`.

## Governance

- Pure compile-time: every template expands into standard Pudu nominal records and function types before resolution and C11 lowering.
- Collision-safe: `PolymorphicProps` removes conflicting keys before merging custom props so collisions fail loudly at compile time (`E1070`/`E1071`).
- Annotated with `@since("0.1.5")`.
- Imports: Std.Html, Std.Ui, and Std.Web.Style. Each template reaches its names through these imports, and a caller needs no import under a fixed alias ([[Template Hygiene]]).
- `PropsWithAttributes` describes the attribute pairs an `Html.Element` node carries.
- `FormState[T]` names its mapped parts: declare `type Errors = FieldErrorMap[T]` and `type Flags = FieldFlagMap[T]` so that the declarations name the `errors` and flag fields ([[Expand Template]]).

## Grill Log

- **Q:** Why model `AsyncViewState` and `FormState` as templates instead of generic runtime wrappers? **A:** Templates let callers specialize concrete flat records with field-mapped `errors`/`touched`/`dirty` sub-records (`{ for K in keyof T => ... }`) that compile to zero-overhead C11 structs.

## Referenced by

[[Std Types]] · [[Std Types Web]] · [[ADR-0034-templates-and-extends]]
