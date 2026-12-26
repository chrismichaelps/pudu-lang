---
type: module
path: "@root/lib/Std/SlotMap.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, slotmap, generational-index, keys, data-structures]
aliases: [Std SlotMap]
---

# Std SlotMap

## Purpose

Hold items under keys the map gives out, where a key kept after its item is removed never finds the
item that later takes its place. An index into an array cannot promise that. Entities, open
connections and nodes that refer to one another need it, because a stale reference should find
nothing rather than a stranger.

## Interface

12 exports: the `SlotMap[T]`, `Key` and `Slot[T]` types, `empty`, `size`, `isEmpty`, `insert`, `get`,
`contains`, `update`, `remove`, and `entries`.

### Types

- `SlotMap[T] = { slots: Array[Slot[T]], free: Int, held: Int }`: the slots, the first open slot, and
  the count of items held.
- `Key = { slot: Int, generation: Int }`: where an item is and the generation of its use. Keys compare
  and hash like any record.
- `Slot[T] = Held(Int, T) | Open(Int, Int)`: a slot holding an item with its generation, or an open
  slot with the generation its next item takes and the next open slot.

### Operations

- `empty[T]() -> SlotMap[T]`: a map with no items.
- `size(map: &SlotMap[T]) -> Int` and `isEmpty(map: &SlotMap[T]) -> Bool`: the count of items held.
- `insert(map: &SlotMap[T], item: T) -> (SlotMap[T], Key)`: the map with the item added, and the key
  it is under. An open slot is reused before the slots grow.
- `get(map: &SlotMap[T], key: Key) -> Option[T]`: the item under a key, or `None` when it was removed.
- `contains(map: &SlotMap[T], key: Key) -> Bool`: whether an item is under a key.
- `update(map: &SlotMap[T], key: Key, change: fn(T) -> T) -> SlotMap[T]`: the map with the item under
  a key changed. A key that finds nothing changes nothing.
- `remove(map: &SlotMap[T], key: Key) -> SlotMap[T]`: the map without the item under a key. A key that
  finds nothing removes nothing.
- `entries(map: &SlotMap[T]) -> Array[(Key, T)]`: every key with its item, in the order of the slots.

## Governance

- **A key is a generation, not a position.** Each use of a slot takes a new generation, and a key is
  valid only while its generation matches the slot's. A removed key therefore finds nothing even after
  its slot has been used again.
- **Removal is idempotent.** Removing a key twice is the same as removing it once, because the second
  removal finds nothing and changes nothing.
- **One map's key means nothing in another.** A key carries a slot number and a generation, and no
  reference to the map that issued it. Passing a key to a different map finds whatever happens to be
  in that slot with that generation, so keys stay with the map they came from.
- **Updates keep the key.** `update` writes the new item under the same key and generation, so a
  caller holding a key still finds the item after a change.

### Linkage

- **Requires:** nothing beyond the prelude.
- **Consumed by:** programs; nothing in `Std` depends on it.

## Algorithm

`insert` takes the first open slot from the free list when there is one, and reads its generation and
the next open slot from the `Open` record. Without one, it appends a new `Held` slot at generation
zero. `remove` writes an `Open` record into the slot with the generation one above the key's, and
makes that slot the head of the free list. The generation therefore advances on every removal, and
each later use of the slot takes the advanced value. `get` and `update` compare the key's generation
with the slot's before they touch the item. `placed` writes one slot and returns the new array. Measured,
20,000 updates take 101, 88 and 114 ms on maps of 1,000, 10,000 and 100,000 items, so the time of a
change does not grow with the map.

## Negative Logic (Prohibited Paths)

- No key answers an item whose generation differs from its own.
- No removal leaves a slot both held and on the free list.
- No `insert` hands out a key that another live item already has.

## Edge Cases

- A key whose slot is past the end of the slot array finds nothing.
- Removing an absent key returns the map unchanged, and `size` does not fall.
- A slot that has been freed and taken again gives its new key a higher generation, so the old key
  stays invalid.
- `entries` skips open slots, so the count of entries equals `size`.

## Depth

Twelve exports over one array of slots and one free list. The free list is threaded through the open
slots themselves, so the map holds no second structure.

## Grill Log

- **Q:** Why carry a generation in the key instead of only a slot number? **A:** A slot number alone
  is reused, so a stale key would silently find a new item. The generation makes a reused slot answer
  only keys issued for its current use. _Rejected:_ a key that is never reused, which would grow the
  slot array without bound.
- **Q:** Why does `update` keep the same generation? **A:** The key is the caller's handle to the item,
  and an update changes the content, not the identity. Changing the generation would invalidate every
  key held elsewhere after a simple write.
- **Q:** Should a key record which map issued it? **A:** No. It would cost a field in every key and
  need a source of distinct map numbers, which a value without effects cannot draw from; the rule is
  stated instead: one map's key means nothing in another map.
- **Q:** Why is removing twice allowed? **A:** A caller that removes on two paths should not have to
  know which path ran first. The second removal finds nothing and leaves the map as it is.

## Referenced by

[[src/Std/_MOC]] · [[Std RingBuffer]] · [[architecture/STDLIB]] · [[Uses Slot Map All]]
