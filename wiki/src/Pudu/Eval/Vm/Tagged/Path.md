---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Path.hs"
fidelity: Active
layer: 4
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Path]
---

# Eval Vm Tagged Path

## Purpose and interface

Layer 4 planning of a write into an array or record that stands inside another value, as `grid[i][j] = v`,
`rows[i].name = v`, `state.items = state.items.push(v)`, `buckets[i % 64] = buckets[i % 64].push(v)`, and the
`pop` of the same shapes. It imports [[Eval Vm Tagged Aggregate]] for `owning`, `settled` and `storedAs`,
[[Eval Vm Tagged Isa]], [[Eval Vm Tagged Kind]], and [[Eval Vm Tagged State]]. [[Eval Vm Tagged Emit]] calls it
for every `=` whose target is a field or element chain.

| Export | Role |
|---|---|
| `emitPathAssign` | `place = value` where the place is two or more steps from its name |
| `emitPathGrow` | `place = place.push(v)` and `place = place.pop()` on an array at the end of the place |
| `isDeep` | whether a target is two or more steps from its name |

## Steps and places

A place is a name followed by field and element steps. An element step carries an index expression, which must be
an integer. A place that starts from a name outside the layout, or that holds a step that is not a field or an
element, is not planned here.

## Contract

- The name's storage is given to the write once, through `owning`, as in [[Eval Vm Tagged Aggregate]].
- Each step below the name is given storage of its own with OWN_FIELD or OWN_ITEM, unless its slot is already
  marked as holding storage that nothing else points at. See [[Eval Vm Tagged Isa]].
- The write lands in the last step. A store is SET_FIELD or ARRAY_SET on the owner, which is the register the
  last step gave storage to.
- A grown array is pushed or popped in its own register and stored back with PUT_FIELD or PUT_ITEM, marked, since
  a push may move the array's items.
- The type of the whole is refined with the new held kind through `tRefined`, as a one-step write does. A record
  that would come to contain its own type is refused.
- Indexes are evaluated left to right before the value. The value is then evaluated, and the store follows.
- A store out of range is reported at the name of the place. A push or pop is reported at the index that the
  receiver read, so the fault points where the evaluator points.

## Growing a nested array

`emitPathGrow` accepts `place = place.push(value)` and `place = place.pop()` only when the receiver of the method
is the same place as the target, with the same steps. Indexes must be written alike: names, literals, unary and
binary operators, and field reads of the same shape. An index that differs is not the same place, so the
statement is not planned here.

The receiver is read before the value, so an element missing from the array is reported where the receiver is
read. The value of a push is evaluated after the receiver and before the grow, and it is stored as the element kind
of the array.

## Refusals

The planner declines, and the statement falls back to the evaluator, when:

- the name is pinned, or its storage is not owned for the write;
- an index or the value assigns a name, as decided by `settled`;
- a step is not a field of a record or an element of an array in the kind the planner holds;
- the target is a compound assignment, which this module does not plan;
- the record would come to contain its own type.

## Invariants

- Storage is given to each step at most once per write, and a step already marked is never copied.
- A write changes one slot's value. Every other slot, and every other name, keeps the value it held.
- Indexes and the value are read in the order of the source, and a write whose index or value assigns is never
  planned here.

## Dependencies and consumers

Requires [[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Kind]], and [[Eval Vm Tagged State]].
Consumed by [[Eval Vm Tagged Emit]].

## Resolved Grill Log

Resolved 2026-12-25.

- **Q:** Why give each step its own storage instead of copying the whole outer value? **A:** A step's storage is shared
  only when another slot points at it. Giving storage only to the steps on the path, and only when they are not
  marked, copies the least, and a copy made in one write is kept by later writes, since the mark stays on the slot.
- **Q:** Why store a grown array back rather than leave it in its register? **A:** A push may move the array's items
  to a larger block. The slot must then point at the block that holds the new items, so the grown array is stored back
  and marked.
- **Q:** Why refuse a value or an index that assigns a name? **A:** Such a write reads its index and its storage before
  the value runs, and the value may change either. The same rule holds for the one-step writes in
  [[Eval Vm Tagged Aggregate]].
- **Q:** Why does a push or pop have to name the same place on both sides? **A:** A push to one place and a store to
  another would need two places read at once, and the write would no longer be the single slot the shape describes.
  Requiring the same steps keeps one slot in the statement.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]] · [[Test Eval Nested Writes]]
