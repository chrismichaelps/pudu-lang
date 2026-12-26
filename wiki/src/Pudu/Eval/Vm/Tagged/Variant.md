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

Layer 3 building and testing of the variants of an `Option`, a `Result` and a declared sum. A variant is one slot: its tag, and beside it nothing, one flat part, or the address of a record that holds its parts. It imports [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Isa]], and [[Eval Env]] for the table of carried sums.

| Function | Role |
|---|---|
| `emitSome` | `Some(e)` as a variant with tag 1 and the payload register, when the payload is a nested kind |
| `emitNone` | `None` as a variant with tag 0 and no parts, of kind `KindOption KindPending`; takes the span of the expression |
| `emitVariant` | a declared sum's variant, given its parts in order; a count or kind of parts that the declaration does not give keeps the region out |
| `variantIn` | the owner name, and the tag and kinds of the parts of a variant under a given name |
| `tagCount` | how many tags a kind has, none when it has no variants |
| `tagTest` | the jump that leaves an arm when the tag read into a register is another tag |
| `someOf` | `Some` of a value already in a register, given the span and the register with its kind; the integer conversion builds its answer with it ([[Eval Vm Tagged Convert]]) |

`Option` and a declared sum share this module because both are a tag and their parts. Building them and
testing them is therefore one rule, and [[Eval Vm Tagged Branch]] and [[Eval Vm Tagged Aggregate]] reach both through
the same functions.

## Tags

An `Option` has tag 0 for `None` and tag 1 for `Some`. A declared sum's tags are the positions of its variants in
declaration order (see [[Eval Vm Tagged Kind]]). A variant is built with MAKE_VARIANT. When its parts are inline (`isInline`), the slot holds the one part, which
GET_PAYLOAD reads back. Otherwise the parts are copied into a run of registers, built with MAKE_RECORD, and the slot
points at that record. A part is then read back with GET_VARIANT_FIELD from the record.

## Tag tests

`tagTest` takes a tag already read into a register, so the read happens once per match rather than once per arm.
Tag 0 tests with a jump on the register value. Tag 1 of two tags tests with the opposite jump. Any other tag
compares the register with a constant and jumps when the comparison is false.

## Invariants

- A variant holds the number of parts the declaration gives, each of the kind the declaration gives or a pending kind. A part of another kind is refused.
- A variant with parts that stand behind its slot holds the record of them, and its length word is the tag.
- The tag of a variant is fixed by the declaration, so every value of a type has one encoding whichever region
  packs it.
- A variant with no parts and one with parts are built from the same tag table.

## Failures and negative logic

A variant the VM does not carry, a part that does not match the declared kind, a count of parts other than the declared one, or a name that no table entry answers keeps the region out. The region then falls back to the evaluator, which gives the answer.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Isa]], and [[Eval Env]]. Consumed by [[Eval Vm Tagged Branch]],
[[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged Call]], [[Eval Vm Tagged Convert]], and [[Eval Vm Tagged Emit]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1351.

- **Q:** Why one module for `Option` and declared sums? **A:** Both are a tag and their parts, so building
  and testing them is one rule. A second module would repeat the tag encoding and the test in two places, and the
  two could drift apart.
- **Q:** Why read the tag once per match? **A:** Arms are tried in order, so every later test follows the first
  read. A read per arm would repeat the same instruction for a value that cannot change inside the match.

Resolved 2026-12-25.

- **Q:** Why lay parts out as a record when they do not fit the slot? **A:** A slot has one payload word. A variant with several parts, or with a part that needs storage, needs somewhere for them. A record already has that layout and the reads the VM has for it. The slot's length word stays the tag, which GET_VARIANT_FIELD does not check.

## Tuple parts and array items (#1408, #1409)

`someWhen` builds `Some` of a part when a register holds true and `None` otherwise. The part is read only on the true path, so a read past the end of an array is not performed. [[Eval Vm Tagged Convert]] builds its result with it too (#1408).

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Branch]] · [[Eval Vm Tagged Aggregate]] · [[src/Pudu/Eval/_MOC]]
