---
type: module
path: "@root/test-fixtures/stdlib/UsesJsonPatchAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, json, json-patch]
aliases: [Uses Json Patch All]
grammar: "[[grammar/pudu]]"
---

# Uses Json Patch All

## Purpose and interface

Executable fixture for [[Std Json Patch]]. It answers how many of its 69 assertions held, and the
spec [[Json Change Spec]] compares that count with 69.

Imports:

- `import Std.Json as Json`
- `import Std.Json.Patch as Patch`
- `import Std.Json.Pointer as Pointer`

The assertions cover:

- each operation applied to objects and lists, and a patch that fails part way leaving the document
  as it was;
- a refused patch naming the operation that failed, counted from nought, with the cause;
- `test` comparing numbers by value and objects in any key order;
- `move` and `copy`, and a `move` into itself refused as `Within`;
- `difference` turning one value into another, checked by applying it back, for pairs of objects,
  lists with items added, removed and changed at either end, and unequal kinds;
- merge patch removing keys with `null` and merging objects in turn.

## Grill Log

- **Q:** Why does the fixture check the difference by applying it? **A:** A difference that was
  well formed but applied to a different result would pass a text comparison of the patch itself.
  Applying it to the first value and comparing the result with the second tests the one property the
  difference has to keep.
- **Q:** Why check the encoded length as well as value equality in `applies`? **A:** Value equality
  ignores how a number was written, and the length check confirms that the document written out is the
  same size as the expected text, so a number kept in a different form is caught.

## Referenced by

[[Std Json Patch]] · [[Json Change Spec]]
