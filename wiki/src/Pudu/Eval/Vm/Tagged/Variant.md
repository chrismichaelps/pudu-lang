---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Variant.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Variant]
---

# Eval Vm Tagged Variant

## Purpose and interface

Layer 3 building and testing of the variants of an `Option` and of a carried sum. A variant is one slot: its
tag and at most one scalar payload. It imports [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], and
[[Eval Env]] for the table of carried sums.

| Function | Role |
|---|---|
| `emitSome` | `Some(e)` as a variant with tag 1 and the payload register |
| `emitNone` | `None` as a variant with tag 0 and a zero payload, of kind `KindOption KindPending` |
| `emitVariant` | a declared sum's variant, given its payload or none; a payload of another kind keeps the region out |
| `variantIn` | the owner name, and the tag and payload kind of a variant under a given name |
| `tagCount` | how many tags a kind has, none when it has no variants |
| `tagTest` | the jump that leaves an arm when the tag read into a register is another tag |

`Option` and a declared sum share this module because both are a tag and at most one scalar. Building them and
testing them is therefore one rule, and [[Eval Vm Tagged Branch]] and [[Eval Vm Tagged Aggregate]] reach both through
the same functions.

## Tags

An `Option` has tag 0 for `None` and tag 1 for `Some`. A declared sum's tags are the positions of its variants in
declaration order (see [[Eval Vm Tagged Kind]]). A variant with a payload is built with MAKE_VARIANT, and its
payload is read back with GET_PAYLOAD.

## Tag tests

`tagTest` takes a tag already read into a register, so the read happens once per match rather than once per arm.
Tag 0 tests with a jump on the register value. Tag 1 of two tags tests with the opposite jump. Any other tag
compares the register with a constant and jumps when the comparison is false.

## Invariants

- A variant holds one scalar at most. A payload of a kind the declaration does not give it is refused.
- The tag of a variant is fixed by the declaration, so every value of a type has one encoding whichever region
  packs it.
- A bare variant and a constructor call with a payload are built from the same tag table.

## Failures and negative logic

A variant the VM does not carry, a payload that does not match the declared kind, or a name that no table entry
answers keeps the region out. The region then falls back to the evaluator, which gives the answer.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], and [[Eval Env]]. Consumed by [[Eval Vm Tagged Branch]],
[[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged Call]], and [[Eval Vm Tagged Emit]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1351.

- **Q:** Why one module for `Option` and declared sums? **A:** Both are a tag and at most one scalar, so building
  and testing them is one rule. A second module would repeat the tag encoding and the test in two places, and the
  two could drift apart.
- **Q:** Why read the tag once per match? **A:** Arms are tried in order, so every later test follows the first
  read. A read per arm would repeat the same instruction for a value that cannot change inside the match.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Branch]] · [[Eval Vm Tagged Aggregate]] · [[src/Pudu/Eval/_MOC]]
