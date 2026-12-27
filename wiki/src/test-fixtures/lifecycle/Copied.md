---
type: module
path: "@root/test-fixtures/lifecycle/Copied.pudu"
fidelity: Active
tags: [fixture, lifecycle]
aliases: [Copied Lifecycle Fixture]
---
# Copied Lifecycle Fixture

## Purpose and interface

Build two types from one record with `Omit`, one unexported and one exported with its own `@since`. The base record marks two members with `@since` values. `main` returns the sum of one field from each built type, which is 3, and the module must produce no diagnostic codes.

## Grill Log

- **Q:** Why must a type built from another one report no codes for the marks its copied fields carry? **A:** A lifecycle mark speaks for the declaration it was written in, and the marks on the base record's fields were written there.

## Referenced by

[[Program Lifecycle Spec]]
