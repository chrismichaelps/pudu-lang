---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Loop/Callback.hs"
fidelity: Active
layer: 3
tags: [module, runtime, performance, vm]
aliases: [Eval Loop Callback]
---

# Eval Loop Callback

## Purpose and interface

Layer 3 of the loop tiers. It runs the array callbacks `map`, `filter`, and `reduce` on the tagged VM when the
callback can be lowered in place. Each method answers `Maybe` a value. `Nothing` leaves the call to the
evaluator, which then runs the callback as it always has.

The module exports `mapWhole`, `filterWhole`, and `reduceWhole`. [[Eval Builtin Array]] is the only caller.
It uses [[Eval Loop Tier]] `tryTagged` and imports no other loop module.

## Whole-array methods

Each method is written as the loop it means, over names that no program can spell: `#item` for the element,
`#call` for the callback, and `#out` for the result array or accumulator. The loop is built as syntax and then
given to `tryTagged` with the array plan of `for`. The three methods differ only in what the loop does with the
answer:

| Method | Loop body |
|---|---|
| `mapWhole` | push the answer onto `#out` |
| `filterWhole` | push `#item` onto `#out` when the answer is true |
| `reduceWhole` | assign the answer to the accumulator in `#out` |

The callback's body is lowered in place by the same code that lowers a call inside a loop. A failure inside the
body therefore has the same diagnostic, the same position, and the same call trace as a call written in a loop.

## Declined cases

`mapWhole`, `filterWhole`, and `reduceWhole` each answer `Nothing` without trying the VM when any of these hold:

- the array has fewer than 16 elements (`shortest`), because the setup costs more than the loop saves;
- the value is not a function literal or a function declaration;
- the function has a bound receiver or type witnesses;
- a type in the run implements `Drop`;
- the run is compile-time folding, which has no effects and counts its step limit in loops only, so a loop
  lowered there would not be counted against that limit;
- the call depth is at the limit;
- the engine does not carry the array.

A declined case is not an error. The evaluator runs the call, and reports any fault it finds, as before.

## Algorithm and invariants

1. Check the declined cases in order. Any match answers `Nothing`.
2. Build the loop syntax for the method.
3. Give the syntax to `tryTagged`. A `Nothing` from the tier answers `Nothing` here.
4. A region commits nothing until it halts, so an answer that `Nothing` leaves is exactly the evaluator's start state.

The loop never names a user binding. The names it uses cannot be spelt in Pudu source, so a program cannot shadow
them and the loop cannot read or write a name of the caller by accident.

## Why an effect never reaches the loop

A body with an effect does not lower. Effects run through the evaluator, in order, with their own handlers, and
a tagged region has no way to perform them or to resume after them. The lowering rules in [[Eval Vm Tagged Call]]
leave such a body to the evaluator, so an effect never runs inside a region.

## Failures and negative logic

The module does not decide the meaning of a callback. It does not accept a value it cannot lower, and it does not
change a result the evaluator would give. A fault inside the body reaches the caller through the lowered call
trace of [[Eval Vm Tagged Run]], and a declined call reports nothing.

## Dependencies and consumers

Requires [[Eval Loop Tier]] (`tryTagged`), [[Eval Env]] (call depth, effects, `Drop` status), [[Eval Value]], and
[[Syntax Tree]] for the loop syntax. Consumed by [[Eval Builtin Array]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1357.

- **Q:** Why is the loop built as syntax instead of a separate emitter? **A:** A separate emitter would lower the
  callback body a second time and keep its own diagnostics, positions, and call trace. Building the loop as syntax
  gives one lowering for a call in a loop and a call in `map`, so a fault reads the same in both. The loop goes
  through the same planner as a user loop, and any change to lowering reaches the three methods at once.
- **Q:** Why do effects never reach the loop? **A:** An effect must run in the evaluator, in order, with its own
  handler, and a tagged region can neither perform it nor resume after it. A body with an effect does not lower,
  so no effect is ever run inside a region. The folding run is declined separately, because its step limit
  counts loops only.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Builtin Array]] · [[Eval Loop Tier]] · [[Eval Loop Plan Cache]]
