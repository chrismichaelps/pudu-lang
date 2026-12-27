---
type: module
path: "@root/test/Pudu/Eval/FloatFunctionSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm, jit]
aliases: [Test Eval Float Function]
---

# Test Eval Float Function

## Purpose and interface

Property suite for float functions and for the built-in methods of numbers inside a loop. It checks that each lowered
call answers what the evaluator answers, at the edges of the function's range and for values that are not numbers.

The module exports `floatFunctionProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]]. Each property runs a set of programs and requires every program to agree with the evaluator.

## Algorithm and invariants

The programs are built from the kernel table in the float kernel module. Kernels are grouped by their argument shape:
functions of one value, and functions of two values. The grouping uses `floatKernelShape`, so a new kernel is tested
when it is added to the table, with no change to this module.

The six properties are:

| Property | Checks |
|---|---|
| every function of one value | each kernel of one argument, over the halves, zeros of both signs, whole-number limits and non-numbers |
| every function of two values | each kernel of two arguments, over the same values |
| bits, whole parts and conversions | ROUND in each mode, INT_TO_FLOAT, FLOAT_TO_INT, FLOAT_BITS and BITS_FLOAT |
| methods of numbers | `toInt`, `clamp`, `min`, `max`, `signum` and the other lowered methods |
| an overflowing method | a method whose result leaves the range reports the evaluator's diagnostic |
| a redeclared name | a program that declares a kernel's name again gets the declared function |

Values are fixed in one list so that every property uses the same inputs. The invariant is that the loop and the
evaluator produce the same value or the same diagnostic for every input.

## Failures and negative logic

- A difference in the value, or a diagnostic that differs, fails the property with the program that differs.
- A program the machine code declines still runs on the evaluator, so it can agree with the reference without being
  compiled. The planner pages say which programs are compiled.

## Dependencies and consumers

Requires [[Eval Vm Coverage Tests]] for `agrees`, and the float kernel and numeric method tables. Consumed by the test
runner through [[Test Main]]. The properties check the lowerings of [[Eval Vm Tagged Numeric]], which is the code under test.

## Resolved Grill Log

Resolved 2026-12-26, refs #1418.

- **Q:** Why group the kernels by argument shape? **A:** A function of one value and a function of two values need
  different programs. The grouping keeps each property to one shape.
- **Q:** Why are the inputs one shared list? **A:** A value that fails for one kernel is then reproducible for all of
  them, and the list covers the cases the range tests depend on.
- **Q:** Why compare with the evaluator and not with fixed answers? **A:** The evaluator is the reference for the language.
  The library functions are the same on both sides, so a fixed answer would only restate one platform's results.
- **Q:** Why is a redeclared name tested? **A:** Its lowering must not replace the program's own function. This is the
  case that the guard in the numeric lowering exists for.

## Referenced by

[[Eval Vm Tagged Numeric]] · [[Eval Vm Coverage Tests]] · [[Test Eval Machine Code]] · [[src/test/_MOC]]
