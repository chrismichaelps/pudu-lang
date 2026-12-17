---
type: module
path: "@root/test-fixtures/stdlib/UsesTimeFormat.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Time Format]
---

# Uses Time Format

## Purpose and interface

What a moment written as text promises. Every check is against a date whose answer is known independently, including the ones a calendar gets wrong: a century that is not a leap year, a century that is, and a moment before the count of milliseconds starts.

Imports:

- `import Std.Result as Result`
- `import Std.Time.Format as Format`
- `import Std.Time.Format {Malformed, OutOfRange}`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The day count starts where the format says it does.

## Referenced by

[[Std Result]] · [[Std Time Format]]
