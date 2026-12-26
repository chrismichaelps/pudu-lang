---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Inputs.hs"
fidelity: Active
layer: 2
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Inputs]
---

# Eval Vm Tagged Inputs

## Purpose and interface

Layer 2 memory of the arrays a run was entered with. A loop entered many times over one array would
otherwise pack that array on every entry. This module keeps the packed form of the last arrays, per run,
and answers a region's inputs from it. It imports [[Eval Vm Tagged Pack]].

| Function | Role |
|---|---|
| `inputKind` | the kind a value is carried as in a region, or no kind when the VM carries it as none |
| `heldInputs` | splits a region's inputs into those that may use kept items and those packed for this run only |
| `keptItems` | the packed items of a long array inside a record, tuple or array, kept for the run |

## What is kept

Per run the module keeps the last 32 arrays of 32 or more items that a region was entered with, and the long arrays
inside them. Each entry
is found again by the identity of the array, and records:

- the kind the VM carries the array as, or that it carries none,
- its packed items, once they were packed.

The packed bytes kept take at most 64 MiB together, counted with what each array holds. A run without a plan cache keeps nothing.

## Identity

An array is found by identity and not by contents. An array that is entered again is the same value in the
run, so identity answers at once. Comparing contents would read the array again, which is the cost this
module removes.

## Arrays inside values

A record, tuple or array may hold a long array, and the run keeps that inner array too. `kindIn` works out a value's kind and
reads a long array inside it only the first time, so a record of long arrays is classified once per run. A field or item whose
kind is not nested leaves the whole value unclassified. `keptItems` gives the packed items of an inner array through the same
run record as a top-level input, so the array is packed once for every entry that reads it.

## Writes

Only an input the region never writes may use kept items. A region writes in place to the arrays it owns, so
the packed items of an array it changed would be stale for the next entry. `heldInputs` places a written
input in the set that is packed for this run only. The entry after that run reads the array as it stands.

## Invariants

- A kept entry is used only when the array's identity matches. A different array with equal contents is
  packed again.
- The kept bytes never exceed 64 MiB together, and the count of kept arrays never exceeds 32.
- An input that the region writes is never answered from a kept entry.
- A run without a plan cache has no kept entries.

## Failures and negative logic

An array below 32 items is not kept, and its entry is packed as it was before this module. A value the VM
carries as none has no kind, and `inputKind` answers that it carries none. A kept entry gives the same packed
items the packing gives, so this module does not change a result.

## Dependencies and consumers

Requires [[Eval Vm Tagged Pack]]. Consumed by [[Eval Vm Tagged Run]] and [[Eval Loop Plan Cache]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1363.

- **Q:** Why identity and not contents? **A:** Comparing contents would read the array again, which is the cost
  the module is meant to remove. Identity is one comparison, and a run holds the same value under the same
  identity from one entry to the next.
- **Q:** Why may a kept array not be written? **A:** A region writes in place to arrays it owns. If the kept items
  of a written array were reused, the next entry would read the change as if it were the packed value, and
  the result would differ from the evaluator's.

Resolved 2026-12-25.

- **Q:** Why classify an array inside a record once per run rather than on each entry? **A:** The kind and the packed items of a long array depend only on that array, which the run holds from one entry to the next. Repeating the work on each entry adds nothing.

## Referenced by

[[Eval Vm Tagged]] · [[src/Pudu/Eval/_MOC]]
