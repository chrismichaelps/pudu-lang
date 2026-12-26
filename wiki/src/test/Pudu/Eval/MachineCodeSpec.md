---
type: module
path: "@root/test/Pudu/Eval/MachineCodeSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm, jit]
aliases: [Test Eval Machine Code]
---

# Test Eval Machine Code

## Purpose and interface

Property suite for loops that run as machine code in the register VM ([[Eval Vm Tagged]]). It checks that a loop
whose code is generated answers as the evaluator does in seven situations: more live scalars than hardware
registers, values that outlast the instructions the interpreter runs, scalars that share a hardware register,
a field past the reach of one load, wide and unsigned arithmetic, faults, and a run that starts again when its room runs out.

The module exports `machineCodeProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]]. Each property runs a set of programs and requires every program to agree.

## Algorithm and invariants

Each group is a list of programs, each given as declarations, a loop and a result expression. The evaluator with the
register VM off is the reference.

| Property | Programs | What the programs exercise |
|---|---|---|
| more live scalars than registers keep their values | `crowded` at 3, 16, 17, 40, 70 and 150 | that many integers and floats, each fed from the one before it each turn, and an array that takes a sum per turn |
| live scalars outlast the interpreter's instructions | `across` (five programs) | a map insert, float arithmetic, a record with fields, a text join, a string length, an option; each loop carries values through a call into the interpreter |
| scalars that share a register keep apart | `sharing` (four programs) | scalars with short spans in turns of nested loops, a `while` with `break` and `continue`, and a value carried from one turn to the next |
| a field past the reach of one load is still that field | `reaching` at 2045, 2046, 2047, 2048 and 2500 | a record of that many fields plus one, read and written at its last field in a loop, with fields 0, 1 and 452 also read |
| wide and unsigned arithmetic matches | `wide` (three programs) | unsigned hashes and divides, the least signed word divided and taken by a remainder, and shifts |
| faults report the evaluator's diagnostics | `faults` (six programs) | integer overflow in multiply, unsigned overflow in multiply and subtraction, an index past the end, a division by zero, and a doubling that overflows after a map insert each turn |
| a run short of room starts again whole | `roomy` (two programs) | an array grown to 6000 items, and a text grown by 8000 bytes, sizes that outgrow the arena's first room |

`crowded` builds `count` integer and `count` float variables. Each turn updates every integer from the one before it,
with `(a * 3 + from + t) % 10007`, and every float with `f * 0.5 + from`. An array takes the sum of the first and the
last integer each turn, so the answer shows every value.

## Failures and negative logic

A property fails when a program answers differently from the evaluator. A program the planner declines or refuses runs
on the evaluator and agrees with itself, so it passes without showing that the machine code ran. The suite does not
read the generator's output to check that a region was compiled; that is covered by the cache and the planner pages,
[[pudu_vm_jit]] and [[pudu_vm_plan]].

The `faults` group checks the fault code and the diagnostic through `agrees`. A fault raised by the machine code is
compared with the evaluator's fault, not with a fixed code.

## Dependencies and consumers

Requires [[Eval Vm Coverage Tests]] for `agrees`. Consumed by the test runner through `machineCodeProperties`.
The shared array suite [[Test Eval Shared Array]] covers writes to an array another name holds, a case not in this suite.

## Resolved Grill Log

Resolved 2026-12-26, refs #1416.

- **Q:** Why check the crowded program at 3, 16, 17, 40, 70 and 150 scalars? **A:** 16 is the number of integer hardware
  registers and 17 is one more, so both sides of that limit are tested. 40, 70 and 150 are well past the 32 hardware
  numbers of the plan, so most scalars stay in their slots.
- **Q:** Why compare with the evaluator and not with a fixed answer? **A:** The evaluator is the reference for the
  language, and a fixed answer would hold for one lowering only. The suite must hold for any lowering the planner makes.
- **Q:** Why include programs that the machine code declines? **A:** A declined program still runs on the evaluator, so a
  program that stops being compiled cannot make the suite fail by itself. The suite is for the programs that are
  compiled, and the planner pages say which ones those are.

## Referenced by

[[Eval Vm Coverage Tests]] · [[Eval Vm Tagged]] · [[pudu_vm_jit]] · [[pudu_vm_plan]] · [[src/test/_MOC]]
