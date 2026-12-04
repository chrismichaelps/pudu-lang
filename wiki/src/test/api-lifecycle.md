---
type: module
path: "@root/test/api-lifecycle.mjs"
fidelity: Active
subsystem: "[[Tooling]]"
tags: [test, api, lifecycle, output]
aliases: [API Lifecycle Output Gate]
---
# API Lifecycle Output Gate

## Purpose and interface

Runs a supplied built Pudu executable with `api --json` on `test-fixtures/lifecycle/Inherited.pudu` and parses the result as schema 2 of [[Cli Api]]. The fixture declares a module header with `@since("0.1.0")` and `@unstable("shapes")`, a record with a member added in a later release, a sum with a deprecated variant, a deprecated function with a replacement path, an ordinary function and a constant with `@since`.

## Invariants and failures

- The document has `schema` 2 and a string `version`.
- Every export has `module` `Inherited`, carries `shape`, and has stability `{state: "unstable", feature: "shapes"}`, inherited from the module header.
- `SIDES` reports `since` `0.1.1`, overriding the header's `0.1.0`. `main` inherits `0.1.0`.
- `surface` reports `deprecated` with `since` `0.1.4`, note `area is width times height`, and `useInstead` `Inherited.area`. `area` has no `deprecated` field.
- The member `height` of `Box` reports `since` `0.1.4`. The member `Dim` of `Tone` reports `deprecated.since` `0.1.3`.

A failing assertion or a non-zero exit fails the gate. The output line is the schema and the export count, printed only on success.

## Resolved Grill Log

- **Q:** Compare the whole output to a stored golden file? **A:** No. Each assertion names one declaration and one field, so a failure states which lifecycle value changed. A golden file would report only that the document differs.

## Referenced by

[[Repository Gates]] · [[Cli Api]] · [[test/derive-index]] · [[architecture/API-LIFECYCLE]]
