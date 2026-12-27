---
type: module
path: "@root/test/api-coverage.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, api, coverage]
aliases: [API Coverage Script]
---

# API Coverage Script

## Purpose and interface

Measures how much of the public library the fixtures exercise. It takes the compiler executable and an optional `--report` flag and `--module` filter.

The script:

- reads every public name from the compiler's JSON API index over the library sources, so the measured set is what is actually exported
- counts a reference as a qualified call such as `Text.trim(...)` against an import alias, which is how the fixtures are written
- checks that every public name carries a doc comment

A name only ever called another way is undercounted, which means the floor can demand more coverage than exists and never less.

Usage: `node test/api-coverage.mjs <path-to-pudu> [--report] [--module Std.X]`

## Export coverage

Before measuring, the script reads the names the library's text exports and checks that each one appears
in both `pudu doc --json` and `pudu api --json`. The names come from the source text of every library
module: each `export` declaration contributes the last word before its first delimiter, and each member
of an `export foreign` block is read the same way. A name missing from either index fails the run before
any coverage is measured.

## Grill Log

- **Q:** Why read the text and not a compiler index? **A:** Comparing the compiler's two indexes with each other cannot show a declaration both omit. _Rationale:_ the text is the one source neither index can share a fault with. _Rejected:_ comparing `doc --json` with `api --json`.
- **Q:** Why the last word before the first delimiter? **A:** It is the declared name for every `export` form the library writes, so a new declaration form is checked without editing the script.

- **Q:** Why is the export list read from the compiler rather than kept by hand? **A:** A hand-kept list drifts from the library, and a module that gains an export gains no test with it. Reading the same index the API lifecycle check reads keeps the two in agreement.
- **Q:** Why does an undercount err in one direction only? **A:** A missed call makes coverage look lower, so the floor can only ask for more tests. An overcount would let an untested name pass as tested.

## Referenced by

[[00-INDEX]]
