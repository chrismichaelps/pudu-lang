---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Aggregate.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Aggregate]
---

# Eval Vm Tagged Aggregate

## Purpose and interface

Layer 3 planning of records, arrays, maps, and options. It emits construction, element access, and
in-place mutation for each aggregate kind. It imports [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]],
and [[Eval Vm Tagged Pack]].

## Records

`Name{field: e, ...}` emits each field into consecutive registers in declaration order, taken from the
program's declared record fields, then emits MAKE_RECORD. Member reads address those registers directly.

Records are never mutated in place. A record-kinded name may be assigned a record of the joined kind. Since
no record is changed after construction, two names may share one register safely.

## Arrays

`a = a.push(e)` and `a = a.set(...)` mutate the array in place. An array can start empty: its element
kind is `KindPending` until the first push fixes it. Element kinds are any classified kind.

## Maps

| Operation | Opcode |
|---|---|
| `m.get(k)` | MAP_GET (returns `Some` or `None`) |
| `m = m.insert(k, v)` | MAP_INSERT (in place) |
| `m.contains(k)` | MAP_CONTAINS |
| `m = m.remove(k)` | MAP_REMOVE (in place) |
| `m.size()` | MAP_SIZE |

Keys are any classified integer kind; values are any scalar. An empty map starts with `KindPending` key and
value kinds. The first operation indexes the packed entries into an open-addressing table in the arena
(splitmix64 hash, linear probing, backward-shift deletion, growth at 70 percent load). See [[pudu-vm-map]].

## Options

`Some(e)` emits MAKE_VARIANT with tag 1. `None` is a constant of kind `KindOption KindPending`, and its
payload kind is fixed by the first `Some` that joins with it.

Index receivers and method receivers go through `holdAcross` ([[Eval Vm Tagged State]]).

## Aliasing

A `let` of an aggregate shares the register and marks both names borrowed, so neither is mutated in place,
unless the value is a freshly built record. The VM's push, set, and insert write through to every register
that shares the storage. The declaration case of [[Eval Vm Tagged Emit]] enforces the rule.

## Invariants

- An aggregate is mutated only through `a = a.op(...)` or `m = m.op(...)` on the same name.
- No two names share an array or map register.
- Records are immutable once built.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], and [[Eval Vm Tagged Pack]]. Consumed by
[[Eval Vm Tagged Emit]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why mutate arrays and maps in place? **A:** The planner accepts only `a = a.push(e)`,
  `a = a.set(...)`, and `m = m.insert(k, v)` on the same name, and refuses aggregate aliases. No other name
  can observe the old value, so in-place update is equivalent to the persistent update.
- **Q:** Why may records share a register while arrays and maps may not? **A:** A record is never mutated
  after construction, so sharing cannot be observed. Arrays and maps are mutated, so they must not be shared.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-map]]
