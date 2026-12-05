---
type: module
path: "@root/test-fixtures/stdlib/UsesStdSortAndPrint.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, sort, fmt, out]
aliases: [UsesStdSortAndPrint Fixture]
---

# UsesStdSortAndPrint Fixture

Exercises [[Std Sort]] (`qsort`, `qsortDesc`, `qsortBy`, `qsortOn`, `isSorted`, `nthElement`, `dedupSorted` across random, sorted, reverse, duplicate, and empty inputs) plus `List.partition`, and [[Std Fmt]] / [[Std Out]] (`sprint`, `sprintln`, `sprintSep`, `sprintValues`, `sprintf`, `kv`, `println`, `printInline`, `eprintln`, `eprint`, `printf`, `printfln`, `eprintf`, `eprintfln`, `fprintf`, `dbg`).

## Resolved Grill Log

- **Q:** What edge cases are covered? **A:** Empty/single/duplicate/reverse/large arrays for `qsort` and `nthElement`, plus positional `{}`, `%s`, `%v`, indexed `{0}`/`{1}`, and escaped `{{`/`}}`/`%%` placeholders in `sprintf`.

## Referenced by

[[Std Sort]] · [[Std Fmt]] · [[Std Out]]
