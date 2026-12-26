---
type: module
path: "@root/test/Pudu/Eval/CharacterLoopSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Character Loop]
---

# Test Eval Character Loop

## Purpose and interface

Property suite for loops that use a character's code, the character of a code, a character shown as text, and values written after a text. The
register VM ([[Eval Vm Tagged]]) lowers `code()` and `charFromCode(value)` in [[Eval Vm Tagged Character]], and
`display` of a character in [[Eval Vm Tagged Text]]. Each program is run by the VM and by the evaluator, and the two
answers must agree.

The module exports `characterLoopProperties`, a list of four named properties for the test runner. It uses `agrees`
from [[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The edges property runs a loop over codes at every boundary of the character ranges: the lowest and highest 64-bit
  values, zero, the ends of the two ranges, the first code above the surrogates, the last code point, the first code
  above it, and a code that wraps to a small value when narrowed. It collects `charFromCode` answers as options, and
  the codes of the characters it finds, and folds a text's characters into a number. It also walks a text and turns
  upper case letters to lower case by `code()` and `charFromCode`.
- The shown property runs `display` of each character found from the codes, appends to a text, and compares the
  bytes. It also builds text from the characters of mixed lengths through a hole (a hole is a `display` call), and counts
  the bytes of a shown character.
- The joined property (#1414) builds text by a join to a shown value in a loop, with the left text kept by a name and a
  second name holding an earlier text. The programs cover a hole and a `display` after a text, a right side that is a join
  of several parts, text kept in an array while the text it began from grows, a join whose right side reads the left
  name in a block, and the bounds of the signed and unsigned 64-bit words. Each kept text must keep its own bytes, and the
  answer must equal the evaluator's.
- The hidden property declares a function named `charFromCode` and a trait method named `code` for characters, and
  checks that the loop uses the declared names and not the built-ins.

## Failures and negative logic

A property fails when a program's answer differs from the evaluator's answer. A program the planner declines runs on
the evaluator and agrees with itself, so it passes without being counted as lowered.

## Dependencies and consumers

Requires [[Eval Vm Coverage Tests]] for `agrees`. Consumed by the test runner through `characterLoopProperties`.

## Resolved Grill Log

Resolved 2026-12-25, refs #1413.

- **Q:** Why run the codes at the range edges and not sample them? **A:** The lowering decides a code by its two ranges,
  so the failures sit at the bounds. A sample that misses a bound would pass a wrong range.
- **Q:** Why include a program that declares its own `charFromCode` and `code`? **A:** The lowering is used only while the
  name holds the built-in. A program that declares its own name must get its own answer, and the spec is the check.

## Joined values group (#1414)

A group of eight programs in the joined property. Each keeps an earlier text, or the text it began from, while the name
it belongs to grows, so a write that changed bytes another text reads would show as a difference from the evaluator.

Resolved 2026-12-25, refs #1414.

- **Q:** Why keep an earlier text in a second name? **A:** A text written in place grows at the arena top. A kept text that
  shares its bytes would change if the in-place write reached past its end, so the group checks that no kept text changes.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Character]] · [[Eval Vm Coverage Tests]] · [[src/test/_MOC]]
