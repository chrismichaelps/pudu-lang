---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Text.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Text]
---

# Eval Vm Tagged Text

## Purpose and interface

Layer 3 lowering of the text forms in a loop. `emitShown` exports the one function of the module. It lowers
`display` and `show` of an integer or a `Bool` to STR_OF (72), which writes the text into the arena, and
`display` of a text to the text itself. It imports [[Eval Vm Tagged State]] for the planner state and registers,
and [[Eval Vm Tagged Kind]] for the kinds it tests.

| Function | Role |
|---|---|
| `emitShown` | the text of a `display` or `show` call, lowered into a register when the call is one of the forms above |

The module is consumed by [[Eval Vm Tagged Emit]], which calls `emitShown` for a call whose callee is a name and
whose argument is a value of the tagged engine.

## Lowering

- `display(n)` and `show(n)` of an integer, signed or unsigned, lower to STR_OF with the register of `n`. The
  register of the result holds a text, and a later use of it follows the rules for a text register.
- `show(b)` and `display(b)` of a `Bool` lower to STR_OF with the register of `b`.
- `display(s)` of a text yields the register of `s`. No copy is made and no instruction is emitted.

The text written by STR_OF is the text the evaluator gives for the same value. The arena writes it, so the
region's memory grows by the length of the text, and the reclaim rule in [[Eval Vm Tagged Reclaim]] may give
that memory back when the turn ends.

## Callee check

The callee must be the built-in function. The plan records the built-in as `Held`, so the plan records the
binding it depends on. A binding of the same name that a program declares itself is not the built-in, and it is
not lowered. A later entry that finds a different binding replans, as [[Eval Loop Plan Cache]] does for any held
name.

## Invariants

- A call is lowered only when its callee is the recorded built-in and its argument is an integer, a `Bool`, or a
  text. Any other callee or argument kind stays with the evaluator.
- STR_OF produces the same bytes for the same value, so a loop that repeats the call builds equal texts.
- A text that is not lowered is never half lowered: the call is left whole, so the evaluator answers it.

## Failures and negative logic

A callee that is not the built-in, an argument of another kind (a record, an array, an option, a float), or an
argument count other than one keeps the call with the evaluator. The region then falls back as a whole, and the
evaluator answers the program. A fault raised by the evaluator keeps the diagnostic and span it has without the VM.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]] and [[Eval Vm Tagged Kind]]. Consumed by [[Eval Vm Tagged Emit]]. The C side is
`pudu_val_text_of` in [[pudu-vm-text]], which STR_OF calls in [[pudu-vm-core]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1360.

- **Q:** Why lower only integers, `Bool`, and text? **A:** The text of those three kinds is fixed by the value
  alone, so the arena can write it with no call back into the evaluator. A record or a float has a form that
  depends on more than the value, and a second path would have to reproduce it exactly.
- **Q:** Why record the built-in as `Held` rather than match the name? **A:** A program may declare its own
  function with the same name. Recording the built-in as held makes the plan check the binding it depends on, so a
  shadowing declaration keeps the call with the evaluator, and a later entry that sees a different binding replans.
- **Q:** Why does `display` of a text emit nothing? **A:** The text is already a register. A copy would cost memory
  in every turn of the loop for no change in the answer.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Aggregate]] · [[pudu-vm-text]] · [[src/Pudu/Eval/_MOC]]
