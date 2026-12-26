---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Pack.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Pack]
---

# Eval Vm Tagged Pack

## Purpose and interface

Layer 1 conversion between evaluator values and 16-byte tagged slots. Packing runs before a region
executes. Reading back runs after it halts, for the writeback. It imports [[Eval Vm Tagged Kind]].

## Packing

| Value | Packed as |
|---|---|
| integer of a classified kind | kind word from the spec, 64-bit payload |
| `Float64`, `Bool` | kind word, payload |
| `Char` | integer kind word, payload the code point |
| `Str`, `Bytes` | pointer to the UTF-8 bytes, which lie behind the slot in a packed item buffer |
| array | element kind word, `len`, pointer to packed elements; a long array inside another value points at its kept items |
| record | owner, declared field order, each field packed in order behind the slot, so a field may be text, an array or another record |
| `Option` | `VARIANT` value, tag 0 for `None`, tag 1 for `Some`, payload the 64-bit bits of a flat part |
| declared sum, `Result` | `VARIANT` value, tag the variant's position in declaration order; one flat part in the payload, otherwise the parts behind the slot as a record |
| map | kind 10 (MAP), `len` the entry count, pointer to the map header; each entry's key and value are slots of the same buffer, with the storage behind them |

A map is packed unindexed: `cap` is zero and `slots` holds the entries in key order. The header, the entry
slots, and the storage behind every key and value share one buffer, so a map and its text are one allocation.
The first map operation inside the VM builds the open-addressing index in the arena. Keys are a whole number, a
character or text. Values are of any kind that may stand inside another.

## Writeback

The writeback rebuilds each outer name from its register:

- a map is rebuilt in key order, each key and value read at the kind it was packed with,
- an `Option` becomes `Some` or `None`, and a sum becomes the variant its tag names, with its parts read at the kinds it was packed with,
- a record keeps its owner and declared field order,
- an array keeps the element kind the region produced, and any classified element kind is allowed.

## Invariants

- The packed form is a copy. The evaluator's values are not changed until the writeback.
- Packing and the writeback agree on the layout of every kind, so a round trip returns the same value.
- A map's key order is the evaluator's key order.

## Dependencies and consumers

Requires [[Eval Vm Tagged Kind]]. Consumed by [[Eval Vm Tagged State]], [[Eval Vm Tagged Run]],
and [[Eval Vm Tagged Aggregate]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why pack maps unindexed? **A:** The evaluator's map is already sorted by key, so a copy in that
  order is correct and cheap. The index is built only when a region actually uses the map, so a loop that
  only reads its length pays nothing extra.

Resolved 2026-12-25.

- **Q:** Why remember the value behind a long text or a kept array rather than rebuild it on each read? **A:** A loop that carries a long value without changing it reads that value on every turn. Rebuilding it costs more than the turn itself, while the remembered address answers the same value in one lookup.

Resolved 2026-12-25.

- **Q:** Why pack the parts of a variant behind its slot rather than widen the slot? **A:** A slot is one fixed size, and a copied kind must not carry storage with it. Parts behind the slot are sized by `storageOf`, so the same packing and writeback code covers every variant.

Resolved 2026-12-25.

- **Q:** Why put a map's keys and values in the same buffer as its header? **A:** A region reads the entries in order, and
  a long text key or value is read where it lies. One buffer has one owner, so a map and everything behind its keys and
  values need one allocation, not one for each key and value.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Run]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-map]]

## Carried sums (#1351)

- A variant with no parts, or with one flat part, packs into one slot: the variant's position is the tag and the payload word is the value. A variant with several parts, or with a part that is not flat, packs its parts behind the slot as a record, and the slot points at it. `standsBehind` tells the two apart. The slot's length word is the tag in both cases.

## Packed item buffers (#1363)

- `packItems` packs the items of an array of scalars, options, declared sums, or texts into one buffer. [[Eval Vm Tagged Inputs]] keeps that buffer so a later entry over the same array does not pack it again.
- A long text whose bytes the collector does not move is read where it is. The slot points at the text's bytes, and no copy is made.

Resolved 2026-12-25, refs #1363.

- **Q:** Why one buffer for a whole array and not a slot per item? **A:** A region reads the items in order, so one contiguous buffer is what the engine walks. A buffer also has one owner, which lets the kept copy be reused as a whole.
- **Q:** Why read a long text in place? **A:** Its bytes are the largest part of the packing. A copy of them would cost more than the entry it serves, and a text whose bytes the collector does not move can be read where it is.

## Storage behind a slot

`storageOf` gives the bytes a value takes behind its slot when everything in it is copied: text and bytes at their length,
an aggregate at its items, and a variant whose parts stand behind its slot at its parts, each rounded to the slot size. `place` writes a value into its slot and the storage behind
it, and answers where the next storage may go. `packItems` sizes one buffer with `storageOf` and places every item in it.

`Known` maps the address of storage a run reads to the value it was packed from and to its length. Texts and bytes of at
least 256 bytes are remembered when they are packed, and every kept array is remembered when it is given to the run, so a
read of that storage answers the value rather than rebuilding it.

`readerOf` works out how a kind is read once, and the reader is then used for every slot of that kind. Reads of an array of
records therefore do not match the kind again for each item.
