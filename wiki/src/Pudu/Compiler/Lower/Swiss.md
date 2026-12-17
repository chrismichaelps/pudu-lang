---
type: module
path: "@root/src/Pudu/Compiler/Lower/Swiss.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Swiss]
---
# Compiler Lower Swiss

Export lowerSwissPrimitive, swissCallable and swissPrimitive for the six flat-table
primitives. The table type must be laid out as `capacity: Int`, `count: Int`,
`deleted: Int`, `ctrl: Buckets[UInt64]`, `slots: Buckets[(UInt64, V)]`.

| Primitive | Core |
| --- | --- |
| swissTableEmpty | negative capacity refuses with E7004; else the record with a rounded capacity, zero count, zero deleted and two empty stores |
| swissTableSize | the `count` field |
| swissTableEntries | the values of `slots`, in slot order |
| swissTableLookup | `Some` of the pair's value at the slot the find kernel answers, else `None` |
| swissTableInsert | the insert kernel over the table and the (key, value) pair |
| swissTableDelete | the delete kernel over the table and the key |

## Resolved Grill Log

Field reads, store reads and Option construction stay in Core; only probing,
rehashing and the control words run in the runtime. A table of any other
layout refuses at the call. Rejected: probing loops written as Core.

## Grill Log

- **Q:** What layout must a flat table have?
  **A:** Capacity, count, removed-slot count, the control store and the slot store, in that order. The slot store's value type is the table's value type.
- **Q:** Why does the layout check now require `deleted`?
  **A:** The insert kernel decides when to rebuild from the removed-slot count. A table without that field would either miscount or fail mid-insert, so the call refuses it up front instead.
- **Q:** Where is a found value read from?
  **A:** The find kernel answers the slot, and the pair stored in that slot holds the value. Lookup never scans the table again after the find.

## Referenced by

[[Compiler Lower Primitive]] · [[Compiler Lower Intrinsic]] · [[Native Builtin Kernels]]
