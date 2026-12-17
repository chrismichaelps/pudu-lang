---
type: module
path: "@root/src/Pudu/Backend/Runtime/Kernel/Swiss.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Flat Table Kernels]
---
# Native Flat Table Kernels

Export the family's runtime parts and their prerequisites.

The flat table over two stores, as [[Eval SwissTable]] answers it. The parts are:
- `swiss_probe`: walks from the key's slot to a stop. It answers the slot holding the key, or the slot a new pair takes (the first removed slot passed, else the empty slot that ended the probe), or exhaustion.
- `swiss_rebuild`: copies the live pairs in slot order into a fresh table of the rebuilt capacity, with `deleted` at zero.
- `swiss_table`: builds the five-field record `capacity, count, deleted, ctrl, slots`.
- `swiss_insert`: applies the rule in [[Runtime SwissTable Kernels]]. A new key rebuilds first when `needsRebuild` holds; replacing a held key never rebuilds.
- `swiss_delete`: leaves a removed slot and increments `deleted`.

Control bytes live eight to a word in the control store; a missing word reads as all empty.

## Grill Log

- **Q:** Does the flat table use the requested capacity? **A:** No. It uses the rounded capacity, as the interpreter's table does.
- **Q:** Why does the native rebuild walk live pairs in slot order? **A:** So that a table grown or cleaned natively lands every key in the slot the interpreter would pick, and `entries()` lists them in the same order.

Arithmetic is the interpreter's 64-bit arithmetic, so a table record built by hand behaves alike. The stores stay persistent trees; the runtime is generic over their tree operations. `pudu_swiss_capacity` clamps negative requested capacities directly to `16` instead of treating two's-complement `wanted.bits` as a large unsigned target.

## Referenced by

[[Native Kernel Runtime]] · [[Native Builtin Kernels]]
