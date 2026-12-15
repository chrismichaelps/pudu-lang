---
type: module
path: "@root/website/playground/examples/20-derives.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Derives]
---

# Playground Example Derives

## Purpose and interface

Derives equality, ordering, display, and JSON for a `Book` record and a `Shelf` sum with
`derives`. A custom `Columns` trait is implemented with a `derive ... for T: Record` block that walks
`Meta.fields[T]()` at compile time and prints each field under its `@label` attribute name, falling
back to the field name. The `Book` field `length` is shown as `pages` and encoded as `page_count`
through `@label` and `@json`. `main` encodes a shelf, decodes a book, and returns `0` when the
decoded book equals the original.

## Grill Log

- **Q:** Why is the column label an attribute rather than a method? **A:** The derive reads
  `attributeOr("label", ...)` per field, so one declaration on the field sets the heading without a
  separate mapping table.
- **Q:** Why does `Columns` skip fields that do not show? **A:** The `comptime for` clause carries a
  `where F: Show` bound, so only fields with a display form are included in the generated text.

## Referenced by

website/playground/examples/19-time-and-randomness
