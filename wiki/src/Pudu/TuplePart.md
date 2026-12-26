---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/TuplePart.hs"
fidelity: Active
layer: 0
grammar: "[[grammar/pudu]]"
tags: [module, type, runtime]
aliases: [Pudu Tuple Part]
---

# Pudu Tuple Part

## Purpose and interface

Layer 0 table of the names a tuple's parts are read by. A tuple has every one of its parts, so `pair.first` and `pair.second` answer the part itself and are not places. The checker, the evaluator, the loop engine, the native lowering and completion all read this table, so they agree on which part a name stands for. Parts past the second are read by position, as `value[2]`.

| Function | Role |
|---|---|
| `tuplePartNames` | the named parts, `first` then `second`, in the order a tuple holds them |
| `tuplePart` | the position a name stands for in a tuple of a given size, or nothing when the tuple is too short |

## Behaviour

- `first` is position 0 and `second` is position 1. A name is a part only when the tuple is long enough to hold that position, so `(1,).second` has no part.
- A missing part is `E3005` at check time, and the message names the tuple and the part.
- A part is a read, not a place. Assigning to it is `E3077`, the same refusal as assigning to any tuple member. See [[Type Check Place]].
- A tuple read by a name in the evaluator, the loop engine or the native lowering answers the same member. See [[Eval Operator Access]], [[Eval Vm Tagged Aggregate]] and [[Compiler Lower Record]].
- An array has no `second`. Its length is not part of its type, so a read at a position is written `at(i)`, which answers an `Option`.

## Failures and negative logic

`tuplePart` answers nothing for a name other than `first` or `second`, and for a position past the size of the tuple. Each reader then takes its ordinary member path, and for a tuple that path is the missing-member refusal, `E3005` at check time.

## Dependencies and consumers

Consumed by [[Type Check Rule]], [[Eval Operator Access]], [[Eval Vm Tagged Aggregate]], [[Compiler Lower Record]], [[Compiler Lower Body]], and [[Lsp Completion]]. It imports nothing from the rest of the package.

## Resolved Grill Log

Resolved 2026-12-25, refs #1408.

- **Q:** Why a shared table and not a name list in each phase? **A:** Five phases read a part by name, and a list in each could disagree on the order or on which names exist. One table makes the name, the position and the size check one fact. _Rejected:_ a list per phase, which would let completion offer a part the checker refuses.
- **Q:** Why is a part not a place? **A:** A tuple's parts are the tuple, so writing one would be a write of the whole tuple under another name. Assignment already has a single answer for tuple members, which is to build a new tuple. _Rejected:_ allowing `pair.first = 3`, which would make a tuple's place rules differ from a record's only in the spelling.
- **Q:** Why only two names? **A:** The names read as the two sides of a pair, which is the form in which the parts are most often named. Longer tuples are read by position, as before. _Rejected:_ names for every position, which would make the tuple's name set depend on its length.

## Referenced by

[[src/Pudu/_MOC]] · [[Eval Operator Access]] · [[Eval Vm Tagged Aggregate]] · [[Type Check Rule]] · [[Std Tuple]]
