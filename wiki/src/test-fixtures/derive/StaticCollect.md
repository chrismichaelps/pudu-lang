---
type: module
path: "@root/test-fixtures/derive/StaticCollect.pudu"
fidelity: Active
tags: [fixture, derive, static]
aliases: [Static Collect Fixture]
---
# Static Collect Fixture

## Purpose and interface

Execute the imported bind strategy and compare exact optional values, nested generic values, absent inputs and ordered failures.

## Algorithm

Exercise the same checked Pudu code in both evaluators and a built executable. Keep success,
absence and typed failure outputs exact; retain the field-bound refusal checks in the existing
suite. Select through complete owner syntax, not return-value inference or parameter positions.
Every source file remains below the default size. No independent approval is claimed.

## Grill Log

- **Q:** Why run both evaluators and a built executable? **A:** The same checked code must give exact outputs in each, so a difference that depends on the evaluator or on code generation shows as a failure.
- **Q:** Why select the owner through complete owner syntax? **A:** Return-value inference or parameter positions would accept selections the language does not name, so the fixture uses the explicit form only.

## Referenced by

[[Derive Library Spec]] · [[src/_MOC]] · [[2026-10-07-static-field-selection]]
