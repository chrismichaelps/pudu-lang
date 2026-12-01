---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Style/Property.pudu"
fidelity: Active
tags: [module, stdlib, web, style, property]
aliases: [Std Web Style Property]
---

# Std.Web.Style.Property

## Purpose and interface

The complete list of CSS property names as a sum type, so an editor completes `Property.` followed by any prefix of a name. Typing `Property.Back` offers every `background-*` property, and each variant renders as its CSS name.

Exports:

- `Property`: 672 variants, covering every property name in the platform reference list, including vendor-prefixed (`Ms`, `Moz`, `Webkit`) and obsolete names.
- `NAMES`: the table from variant to CSS name.
- `name(Property) -> Str`, `set`, `length`, `color`, and `token`, which build typed declarations for the kind of value each property takes.

## Algorithm and invariants

- The variant list is generated from the complete reference list, not from a subset, so a property missing from the type is a gap in the reference, not a choice.
- Each variant has exactly one entry in `NAMES`. The unprefixed name is preferred when a prefixed alias exists, but the aliases remain so older pages still compile.
- Rendering a declaration uses `NAMES`, so the variant's spelling is the only source of the property text in `[[Std Web Style]]`'s `registerProperty` and the declaration builders.

## Dependencies and consumers

Depends on `[[Std Web Style]]` for the declaration type. Consumed by `[[Std Web Style]]` callers that write property names through the typed enum, and by `[[UsesWebStyleScript]]` section 7.

## Resolved Grill Log

- **Q:** Why enumerate all 672 properties instead of the common ones?
  **A:** Completion is the point of the type: a partial list leaves an editor without a suggestion exactly where a page author needs one, and the user cannot tell which names are missing. The full list keeps the set checkable against the reference. _Rejected:_ a curated subset of common properties.

- **Q:** Why keep vendor-prefixed and obsolete names in the same enum?
  **A:** Pages still ship prefixed fallbacks, and removing them would force raw strings for exactly those cases. The unprefixed name is documented as preferred, so the enum guides authors without refusing old pages. _Rejected:_ a second enum for legacy names.

- **Q:** Why is the enum separate from the style module?
  **A:** The 672 variants and their table are about 420 lines, which with the rest of the style module would exceed the 500-line source limit. _Rejected:_ folding the list into `Std.Web.Style`.

## Referenced by

[[Std/_MOC]] · [[Std Web Style]] · [[UsesWebStyleScript]]
