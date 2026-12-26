---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Character.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Character]
---

# Eval Vm Tagged Character

## Purpose and interface

Layer 3 lowering of `charFromCode(value)` inside a loop. A character's slot holds its code point, so the code of a
character needs no instruction; that part is in [[Eval Vm Tagged Aggregate]]. This module makes a character from a
code: it tests the code against the two ranges of characters and answers `Some` of the code in the character kind, or
`None`. It imports [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Isa]], and
[[Eval Vm Tagged Variant]] for the `Some` and `None` built, and [[Eval Env]] for the lookup of the name.

| Function | Role |
|---|---|
| `charFromCodeName` | the name `charFromCode`, which the dispatch in [[Eval Vm Tagged Emit]] compares with the callee |
| `emitCharFromCode` | the lowering of one argument to an option of a character; falls back when the name is not the built-in |
| `within` | a register that is true when a code lies in a range, both ends included |
| `beforeSurrogates`, `afterSurrogates` | the two ranges of characters: all code points below the surrogates, and all above them |

## Representation

A `Char` is an integer constant of kind `KindChar` in the register engine. Its slot holds the code point, so
`code()` on a character is the register of the character itself, with the kind platform Int. No instruction is
emitted for it, and [[Eval Vm Tagged Aggregate]] answers it with that register.

A code is a character when it lies in `0 .. 0xD7FF` or in `0xE000 .. 0x10FFFF`. The surrogate range and every code
above the last code point are not characters.

## Lowering

- The argument is emitted first, with the name held as the built-in. Its kind must be the platform signed integer
  (`KindInt PlatformSigned`). Any other kind, including the narrower integer kinds, keeps the call with the evaluator.
- Two range registers are built, one for each range. Each is the conjunction of two comparisons, the lower bound not
  above the code and the code not above the upper bound, so a code below zero is outside the first range.
- The two registers are combined with a bitwise OR. The combined register is the holds test of
  [[Eval Vm Tagged Variant]] `someWhen`, which builds `Some` of the code, in the character kind, when it is true, and
  `None` when it is false.

## Name holding

The lowering is used only while the name `charFromCode` holds the built-in `CharFromCodeBuiltin`. The built-in is recorded
as a `Held` name, so a kept plan is checked again when it is reused. A local binding or a layout entry of the same name
keeps the call out of this module.

## Reason scan

[[Eval Vm Tagged Reason]] does not name a call to `charFromCode` as a fallback reason. Only the arguments are scanned.

## Failures and negative logic

- A name that does not hold the built-in gives `Nothing`, and the region falls back.
- An argument that is not of the platform signed integer kind gives `Nothing`.
- A code that is not a character is not an error here. It yields `None`, which is the answer the evaluator gives.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Variant]], and
[[Eval Env]]. Consumed by [[Eval Vm Tagged Emit]], which calls `emitCharFromCode` for a single-argument call whose
callee is `charFromCode` and which is not in the layout. The character written back as text is lowered in
[[Eval Vm Tagged Text]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1413.

- **Q:** Why no table of characters? **A:** A code is a character exactly when it lies in one of the two ranges, so
  comparisons against the range bounds decide it without a read from memory.
- **Q:** Why does `code()` emit nothing? **A:** The slot of a character already holds its code point. A copy would
  change nothing in the answer.
- **Q:** Why is the argument limited to the platform signed integer? **A:** The lowering checks the kind of the
  argument and accepts only `KindInt PlatformSigned`. Any other integer kind is left to the evaluator.
- **Q:** Why is the reason scan told to skip `charFromCode`? **A:** The call is lowered when its argument is, so a
  fallback is named by the argument. The skip is by name, so a user-defined function with the same name is also
  skipped. See the observed difference below.

## Observed differences

- The dispatch in [[Eval Vm Tagged Emit]] matches a single-argument `charFromCode` call before the inlined-call branch
  is tried. A user-defined `charFromCode` inside an inlined body therefore gets `Nothing` from this module and falls
  back, where it was inlined before this change. Its answer is the same.
- [[Eval Vm Tagged Reason]] skips the name `charFromCode` whatever it is bound to.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Text]] · [[Test Eval Character Loop]] · [[src/Pudu/Eval/_MOC]]
