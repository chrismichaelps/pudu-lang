---
type: module
path: "@root/lib/Std/Mobile/Input.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, native, ui]
aliases: [Std Mobile Input]
---

# Std Mobile Input

## Purpose and interface

Pure value of the typed text controls. It names the keyboard, the return key, the capitalization, and whether the text is masked, corrected and length limited, and it encodes that choice as one INPUT_MODE instruction of [[Std Mobile Stream]]. The host applies the words when the control takes its text. The module performs no I/O.

Exports:
- `type Keyboard = Plain | Email | Number | Phone | Url | Decimal`: keyboard kinds, wire codes 0 to 5 in that order.
- `type ReturnKey = Default | Done | Next | Search | Send | Go`: return key kinds, wire codes 0 to 5 in that order. Pressing the return key of a field reports `Submitted`.
- `type Capitalize = Never | Words | Sentences | Letters`: capitalization kinds, wire codes 0 to 3 in that order.
- `type Input = { keyboard: Keyboard, returnKey: ReturnKey, capitalize: Capitalize, secure: Bool, correct: Bool, limit: UInt32 }`
- `TEXT`: plain keyboard, sentence capitalization, correction on, no limit.
- `EMAIL`: email keyboard, `Next` return key, no capitalization, no correction.
- `PASSWORD`: masked text, `Done` return key, no correction.
- `code(digits: UInt32) -> Input`: number pad, `Done` return key, and a limit of `digits`.
- `keyboardCode`, `returnCode` and `capitalizeCode`: the wire code of one kind.
- `mode(out, node, input)`: writes the INPUT_MODE instruction for the node.
- `same(before, after)`: whether two inputs put the same words on the wire.

## Invariants

- The module is pure and performs no I/O.
- Wire codes come from the const Map tables `KEYBOARDS`, `RETURN_KEYS` and `CAPITALIZES`, keyed by the kind and holding the constants of [[Std Mobile Essentials]]. A kind is looked up in a table, never through an if-ladder or a match.
- `limit` counts UTF-16 units, and `0` means no limit.
- Hosts cut typed and pasted text to the limit at a whole character. They never split a surrogate pair or a combining sequence, and they wait while an input method is composing.

## Negative Logic

- The module never cuts text itself. Text the program sets is not cut by the module, so keeping it within the limit is the program's job.
- No selection or caret control exists yet.
- Text areas do not report `Submitted`, because their return key inserts a line.

## Dependencies and consumers

Depends on [[Std Mobile Stream]] for the INPUT_MODE writer and on [[Std Mobile Essentials]] for the wire constants. Consumers: [[Std Mobile View]], which applies an input through `Typed`, and [[Std Mobile App]], whose `typed` builds one.

## Resolved Grill Log

- **Q:** A new view kind per text option, or a wrapper? **A:** A `Typed(Input, View)` wrapper that adds no node, like `Named`, `Styled` and `Painted`, so `Field` keeps its shape and the diff re-emits only when the input's wire words differ. _Rejected:_ widening `Field` with six more parameters.
- **Q:** Grow the existing INPUT_MODE instruction or add a second one? **A:** Grow it by two words, autocorrect and limit. Both hosts read all of them and report a stream defect for an unknown code or flag. _Rejected:_ a separate LIMIT instruction that could arrive without its mode.
- **Q:** Count the limit in grapheme clusters? **A:** UTF-16 units, which both platforms' text fields count, cut back to a composed-character boundary. _Rejected:_ grapheme counting on one platform only.
- **Q:** Why carry the text with `Submitted`? **A:** The program usually acts on the field's final text when the return key is pressed. Carrying it avoids racing a pending `Changed`. _Rejected:_ a bare tag.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile View]] · [[Std Mobile App]]
