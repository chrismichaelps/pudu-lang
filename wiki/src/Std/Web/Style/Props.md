---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Style/Props.pudu"
fidelity: Active
tags: [module, stdlib, web, css, style]
aliases: [Std Web Style Props]
---

# Std.Web.Style.Props

## Purpose and interface

A flat record of the common properties, so a rule can be written as one record literal in which the editor completes every field. Each field is optional.

Exports:

- `Props`: the record type, with optional fields for display, flex, alignment, gap, sizing, spacing, color, radius, typography, overflow, scroll, opacity and cursor.
- `empty()`: a `Props` with every field unset, to spread from.
- `decls(p)`: the declarations for the set fields, in field order.
- `create(entries)`: builds a `Props` from a list of entries.

## Algorithm and invariants

- `decls` reads each field through a `FIELDS` table with one factory per field, in declaration order. A field that is unset yields nothing. The output order is fixed by the table, so rendered CSS is deterministic.
- Each factory is a closure that passes the field's value to a `set` helper, which wraps it in `Some` only when the field is present.

## Dependencies and consumers

Depends on `[[Std Web Style]]`. Consumed by component code and `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why a flat record with every field optional instead of a list of declarations?
  **A:** A record literal gives the editor the full set of common properties in one completion list, and a missing field is a `None` the type checker sees. A list of declarations lets a misspelled property pass silently. _Rejected:_ free-form declaration lists as the primary API.

- **Q:** Why build declarations from a table of factories instead of a chain of `if let` checks?
  **A:** One factory per field keeps each field's mapping in one line and makes the field list a single place to audit. The chain repeated the same check for every field. _Rejected:_ an `if let` ladder.

## Referenced by

[[Std/_MOC]] · [[Std Web Style]] · [[UsesWebStyleScript]]
