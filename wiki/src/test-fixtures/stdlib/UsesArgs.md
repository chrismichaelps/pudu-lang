---
type: module
path: "@root/test-fixtures/stdlib/UsesArgs.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, args, cli]
aliases: [Uses Args]
grammar: "[[grammar/pudu]]"
---

# Uses Args

## Purpose and interface

Executable fixture for `Std.Args`. The spec `tool()` declares a flag with long and short names, a flag, a value, a required value, and a repeated value. The fixture checks long and short forms, `--name=value`, attached short values, clustered short flags, repeated options (kept in order, last value wins for a single-value option), positional arguments, `--` ending option parsing, a lone dash as a value, unknown options, a value option with no value, a missing required option, numeric values, a fallback, and usage text built from the same spec. Cases 21 to 26 check options switched off with `-/`: an option switched off takes its value and answers nothing through the readers (case 21 compares through `acting`, which clears `switchedOff` so the readers alone are compared), a mistake in one is refused as it would be switched on, a required option switched off is missing while a repeated one leaves the others, `-/x` after `--` or as a value stays text, and `--name=value` on a flag is refused. Case 26 checks that `numberChecked` refuses a non-number given to an option while it is switched off, and that a later enabled value is still answered.

## Grill Log

- **Q:** Why is `--` tested as a separate case? **A:** The file comment says that after `--` nothing is an option, which is how a value that looks like an option is given at all. Test 11 passes `--verbose` after `--` and checks that it is kept as a positional argument.

## Referenced by

[[00-INDEX]]
