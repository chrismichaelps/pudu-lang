---
type: module
path: "@root/src/Pudu/Eval/SwissTable.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, hashtable, swisstable]
aliases: [Eval SwissTable]
---

# Eval SwissTable

## Purpose, interface and invariants

`Pudu.Eval.SwissTable` adapts [[Runtime SwissTable Kernels]] for the evaluator, providing pure wired-in builtins:
- `callSwissTableEmpty`: Constructs a flat hash table with specified initial capacity, rounded to a power of two of at least sixteen.
- `callSwissTableLookup`: Probes from the key's slot and answers `Option[V]`.
- `callSwissTableInsert`: Inserts or replaces a key-value mapping. A new key first rebuilds when the shared rule requires it; replacing a held key never rebuilds.
- `callSwissTableDelete`: Deletes a key, marking its slot removed and incrementing `deleted`.
- `callSwissTableEntries`: Materializes all live entries into an ascending `Array[(UInt64, V)]`.
- `callSwissTableSize`: Returns the live entry count.

The table is a `Table` record with fields `capacity`, `count`, `deleted`, `ctrl` and `slots`. Decode and encode carry all five fields, so a record written by hand must supply `deleted`.

`probeFor` answers a `Probe`: `Holds slot` when the key is at `slot`, `Vacant slot removed` when the key is absent and `slot` is the place a new pair takes (the first removed slot passed, else the empty slot that ended the probe), or `Exhausted` when no slot is free. `rebuild` copies the live pairs in slot order into a fresh table. `insertPair` applies the insert rule over `probeFor` and `rebuild`.

## Grill Log

- **Q:** Require an opaque un-inspectable runtime value? **A:** No; the table representation is backed by canonical metadata and slot storage, allowing safe cross-boundary serialization and debugging.
- **Q:** How are hash collisions resolved? **A:** 7-bit fingerprint matching filters out most empty or mismatching slots before checking the exact 64-bit key.
- **Q:** How are malformed arguments reported? **A:** Wrong types report E7001; invalid arity reports E7003.
- **Q:** Why does a new pair take the first removed slot passed instead of the empty slot at the end of the probe? **A:** Reusing removed slots keeps the table from filling with tombstones. Taking the first one is the same choice the native runtime makes, so both place the pair at the same slot.
- **Q:** Why rebuild by walking live pairs in slot order? **A:** The interpreter and the native runtime must produce identical slots and an identical `entries()` order after a rebuild. A shared walk order is the simplest way to keep them equal.

## Dependencies and consumers

- **Requires:** [[Runtime SwissTable Kernels]], [[Eval Env]], [[Eval Value]].
- **Consumed by:** [[Eval Builtin]], Std Internal FlatMap.

## Referenced by

[[src/_MOC]] · [[Backend Representation Specialization]]

## Canonical record owners (#761)

Native factories and admission use Std.FlatMap.FlatMap as the complete record owner, matching checked source construction.

Resolved Grill Log: identity comes from the checked declaration, never import order or a basename guess. Preserve observable labels, lexical shadowing, field effects and failure provenance; no runtime filesystem lookup. See [[Canonical Runtime Owner Delivery]].
