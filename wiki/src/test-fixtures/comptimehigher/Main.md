---
type: module
path: "@root/test-fixtures/comptimehigher/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, comptime]
aliases: [Comptime Higher Main]
---

# Comptime Higher Main

## Purpose and interface

Executable fixture for compile-time functions that take functions. `doubled` and `raised` are compile-time
functions. `through` applies a given function, and `twice` applies one twice through `through`. Three constants
are folded from these: `FOUR`, `FOURTEEN` and `EIGHT`. `main` returns 3 when all three are correct and 0 otherwise.

## Grill Log

- **Q:** Why may a compile-time function call a function it was handed? **A:** The file's comment records that the
  earlier rule refused such calls and blocked the pattern without adding a guarantee, since effects are refused
  where they occur during folding.

## Referenced by

comptimehigher/Main
