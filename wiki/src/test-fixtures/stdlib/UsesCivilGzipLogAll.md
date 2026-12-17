---
type: module
path: "@root/test-fixtures/stdlib/UsesCivilGzipLogAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, time, compression, logging]
aliases: [Uses Civil Gzip Log All]
grammar: "[[grammar/pudu]]"
---

# Uses Civil Gzip Log All

## Purpose and interface

Executable fixture for `Std.Time.Format.Civil`, `Std.Compress.Gzip`, and `Std.Log`. The file header states that the calendar is checked in both directions, since a reader and a writer that shift a day the same way agree with each other, and each date is also anchored to a day number computed from the calendar. The calendar part covers floored division and remainder, leap years, days in each month, and the day number for many dates including the epoch and a century year that is not a leap year. The compression part checks round trips, the gzip header bytes, configuration bounds, every level including the stored one, refusals by kind (bad magic, short input, unsupported method, truncation), and the output limit. The logging part covers levels and their names, logger naming and fields, the three line formats, the line as a value, and writes through a logger that keeps nothing.

## Grill Log

- **Q:** Why does the fixture check each date against a day number worked out separately? **A:** The file header says a reader and writer that shift a day the same way agree with each other everywhere. The separately computed day number is the only check that ties the pair to the calendar.

## Referenced by

[[00-INDEX]]
