---
type: module
path: "@root/src/Pudu/Compiler/Lower/MultiMap.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Multi Map]
---
# Compiler Lower Multi Map

Export multiMapBody: the Core for `multiMapAdd` or `multiMapContains` over
three operands already in hand, or Nothing when the signature is not the
primitive's. The first operand must be a record whose layout has
`groups: Map[K, Array[V]]` and `occurrences: Map[(K, V), Int]`, with the
other operands typed K and V.

Add holds the operands in locals, tests the key and then the pair with the
shared orderability statement, appends to a group found by one lookup with
an empty default, increments a count found by one lookup with a zero default,
and answers the record with both maps replaced
through `KeyedPut`. Contains is `KeyedContains` of the pair.

## Resolved Grill Log

The record layout is read from solved facts; a different shape refuses
rather than guessing fields. Failure order is key, pair, count, as the
interpreter reports them. A blame flag chooses the call span or the caller
site, so a refusal through a value names the call made through it.
An existing group remains owned by its original map. Appending a value has
the same copy-on-write boundary as any other array update.

Resolved Grill Log: an add whose key and pair cannot hold a function lowers to
one keyed MultiMap add over the record, key and value, in that order.
[[Backend Emit Multi Map]] updates in place what the program holds alone. A key
or pair that may hold a function keeps the step-by-step form, which checks
orderability first.

## Grill Log

- **Q:** In what order does an add fail?
  **A:** The key is tested first, then the pair, then the count is incremented with a checked add. This is the order the interpreter fails in, so the reported refusal is the same.
- **Q:** Which spelling is stored when a key is new?
  **A:** The new key's spelling. Both maps take it, so the groups and the occurrences agree.
- **Q:** What record layout is required?
  **A:** `groups: Map[K, Array[V]]` and `occurrences: Map[(K, V), Int]`. Any other layout is refused rather than guessed.

## Referenced by

[[Compiler Lower Store]] · [[Native Indexed Stores]]
