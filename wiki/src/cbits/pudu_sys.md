---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_sys.c"
fidelity: Active
domain: "[[Std Sys Native]]"
subsystem: "[[Native Runtime Dependencies]]"
tags: [module, native, systems, symbols]
aliases: [Native Systems Shim]
---

# Native Systems Shim

## Purpose and interface

The built-in native systems shim. It is exported to Pudu foreign blocks under the name `pudu_sys`.
Every symbol reachable from the standard library's native systems module is registered in one
table, `pudu_sys_table`, with 184 entries.

`pudu_sys_symbol(name)` looks a name up in that table and returns the function's address, or
nothing when the name is not registered.

The table is sorted strictly by ASCII symbol name, and the lookup is a binary search over it.

## Grill Log

- **Q:** Why is the table sorted by hand rather than built at start-up? **A:** The table is a
  constant array, so it needs no initialisation and the lookup is a single search over
  static data.
- **Q:** Why is the table a fixed list rather than a registry? **A:** Only symbols listed here can
  be reached from Pudu code, so the list is the complete surface of the shim.

## Referenced by

[[Std Sys Native]] · [[Native Runtime Dependencies]]
