---
type: module
path: "@root/test-fixtures/stdlib/UsesBind.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, bind, validation]
aliases: [Uses Bind]
grammar: "[[grammar/pudu]]"
---

# Uses Bind

## Purpose and interface

Executable fixture for `Std.App.Bind`. The file header names three claims: where a value came from is stated rather than searched for, every wrong field is reported at once, and a refusal names no values. The fixture binds fields from path, query, form, and document bodies, checks that a value in the wrong source is not bound, that all four failing fields are reported, that the refusal has status 422, names the fields, and does not echo a value, that a malformed shape gets status 400, that a body is read only when its media type says so (charset is ignored), and that the typed reads (text, whole, count, truth, optional) return the expected values. A field nothing asked for is not bound.

## Grill Log

- **Q:** Why does the refusal carry field names and not the values that were sent? **A:** The file comment says the sender knows what they sent, and a response is a place where something sent could be rendered. The check for the script text confirms that the value is absent from the body.

## Referenced by

[[00-INDEX]]
