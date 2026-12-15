---
type: module
path: "@root/test-fixtures/stdlib/RejectsBlockContextPosition.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Block Context Position]
grammar: "[[grammar/pudu]]"
---

# Rejects Block Context Position

## Purpose and interface

Refusal fixture for a block callback whose context word is not its first parameter. The foreign block callback `Late` is declared as `Late(value: Int64, context)`, with the context last, and is passed as a `block` to `runNow` over the `dispatch_sync` symbol. The file's comment states that a block's invoke receives the block itself first, so the context word must come first.

## Grill Log

- **Q:** Why is the context parameter required to be first for a block but not for other callbacks? **A:** A block's invoke receives the block itself as its first argument, so the context word has to occupy the first slot for the argument mapping to line up.

## Referenced by

[[00-INDEX]]
