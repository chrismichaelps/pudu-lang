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
`display` of a text to the text itself, and `display` of a character to STR_OF in the character form (#1413). It imports [[Eval Vm Tagged State]] for the planner state and registers,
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
- `display(c)` of a character lowers to STR_OF with the character form (3), which writes the code point as UTF-8 (#1413).
  `show(c)` written out for a character is not lowered and stays with the evaluator. An interpolated text reads each hole
  as a `display` call (`renderName` in the expression parser is `"display"`), so a character in a hole is lowered.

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
  text, or a character under `display`. Any other callee or argument kind stays with the evaluator.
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

## Characters (#1413)

`display` of a `Char` writes its code point through STR_OF with the form `textCharacter` (3). The native writer maps a
word that is not a character to the replacement character. A `Char` is an integer constant of kind `KindChar`, so the
lowering reads the slot as the code point.

Resolved 2026-12-25, refs #1413.

- **Q:** Why does `show(c)` of a character stay with the evaluator? **A:** A hole in an interpolated text is a `display`
  call, so a character in a hole is lowered. Only a `show(c)` written out is declined, since the lowering here writes a
  character only under `display`.
- **Q:** Why a new form and not a second instruction? **A:** The writer already takes a form word, and the character form
  is one more value of it.

## Joins to text (#1414)

A `+` whose left side is a text is lowered by `emitTextAfter`. The right side is walked, and:

- A right side that is itself a `+` join is written part by part, from the left, because joining is associative.
- A call to `display` or `show` of a value is written straight after the left text by one STR_PUT instruction for its
  form: STR_PUT_SIGNED (86), STR_PUT_UNSIGNED (87), STR_PUT_BOOL (88) or STR_PUT_CHARACTER (89). The form is the opcode
  offset from 86, so the forms keep the order of their numbers. No text of its own is made for the value.
- A `display` of a text is the text, joined with STR_CONCAT.
- Any other right side is emitted as an expression and joined with STR_CONCAT.

`isShownText` decides whether a name is the built-in `display` or `show` and is not bound in the layout. `shownWord`
gives the word and form of a shown value, or says that the value is already text and is kept. A `show` of a text or
of a character is not lowered there, so a join whose right side is a written `show` of one of those is declined as a whole.
A hole is a `display` and is joined like any other `display`.

The left text grows in place when it ends at the arena top, through `pudu_val_append` in [[pudu-vm-text]]. Otherwise it
is copied once, as a text join always was.

Resolved 2026-12-25, refs #1414.

- **Q:** Why write the value after the text and not make its text first? **A:** The value's text would be made, then
  copied into the join. Writing it straight after the text makes one instruction, with no text of its own.
- **Q:** Why split a right-side join? **A:** Joining is associative, so `a + (b + c)` and `(a + b) + c` give the same
  text, and the split writes each part onto the left in turn.
- **Q:** Why does a join to an empty text not copy? **A:** The empty left text is answered with the right text as it
  is. That check is made in STR_CONCAT. STR_PUT does not make it, so a shown value written to an empty text is written
  into a new allocation.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Aggregate]] · [[Eval Vm Tagged Character]] · [[Test Eval Character Loop]] · [[pudu-vm-text]] · [[src/Pudu/Eval/_MOC]]
