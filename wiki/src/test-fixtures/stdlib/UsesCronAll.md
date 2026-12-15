---
type: module
path: "@root/test-fixtures/stdlib/UsesCronAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, time, cron]
aliases: [Uses Cron All]
grammar: "[[grammar/pudu]]"
---

# Uses Cron All

## Purpose and interface

Executable fixture for `Std.Cron`. Times are measured from 2021-01-01T00:00:00Z, a Friday. The checks cover the next firing after the start for several schedules (every fifteen minutes, daily and hourly macros, weekday names and ranges, both day fields restricted, Sunday as seven, a month name, a stepped hour range), the `matches` predicate, a date that never occurs (no next firing and an empty upcoming list), and exact refusal messages for a field count, an out-of-range minute, a malformed field, an unknown macro, a reversed range, and an unknown weekday.

## Grill Log

- **Q:** Why does the fixture compare refusal messages exactly? **A:** Each refusal check asserts the full cause text, such as the field count or the out-of-range minute, so a generic failure would not pass the check.

## Referenced by

[[00-INDEX]]
