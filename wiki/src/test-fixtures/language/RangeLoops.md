---
type: module
path: "@root/test-fixtures/language/RangeLoops.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges, loops]
aliases: [Range Loops]
---

# Range Loops

## Purpose and interface

Executable fixture for `for` loops over ranges in every loop shape: exclusive and inclusive ends,
empty and reversed ranges, a range bound to a name, `break`, `continue`, nested loops, a labelled
`continue @rows`, indexing an array from a range, and a twenty-million-step count. `main` returns
one total over all of them.

## Grill Log

- **Q:** Does a range loop build the values it walks? **A:** No. The file's doc comment says the
  range is walked from its own ends, so the twenty-million-step loop would stop finishing if the
  values were materialised first.

## Referenced by

[[architecture/SEMANTICS]]
