---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Numeric.hs"
fidelity: Active
layer: 4
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Numeric]
---

# Eval Vm Tagged Numeric

## Purpose and interface

Layer 4 lowering of float functions and of the built-in methods of `Int` and `Float64` inside a loop. A kernel is a
named function of floats, such as the square root or the rounding to a whole part. A numeric method is a method called
on a number, such as `toInt` or `clamp`. Each kernel and each method has its lowering in one table keyed by it, so the
dispatch is a lookup and not a chain of comparisons. The module exports four names:

| Export | Role |
|---|---|
| `kernelNamed` | the kernel of a function name, when the name is one of the float kernels |
| `emitKernel` | the lowering of a call to a kernel, with its arguments, or `Nothing` when the lowering declines |
| `numericMethodOf` | the numeric method of a method name, for the kind of the receiver |
| `emitNumericMethod` | the lowering of a method call on a number, with its arguments |

The dispatch in [[Eval Vm Tagged Emit]] calls `emitKernel` for a call whose name is a kernel and which is not in the
layout. The dispatch in [[Eval Vm Tagged Aggregate]] calls `emitNumericMethod` for a method on a number. The kernel
names come from the float kernel table, and the method names from the numeric method table.

## Representation

A kernel that the machine rounds exactly is one instruction. The square root and the absolute value are the square
root and absolute value instructions of [[Eval Vm Tagged Isa]]. Rounding is ROUND, with the mode in its last operand. The
conversions are INT_TO_FLOAT and FLOAT_TO_INT, and the bit views are FLOAT_BITS and BITS_FLOAT. Every other function of
one or two values is MATH, which names one function of the platform's math library. The evaluator calls the same
library function, so the two answers agree to the last bit.

## Lowering

- A function of one value is lowered by evaluating the argument, which must be a float, and emitting the instruction or
  MATH with the function number. The number is attached to the instruction by [[Eval Vm Tagged State]] `tNumbered`, which
  rewrites the last instruction emitted.
- `toInt` answers `None` unless the value is at least the least `Int` and less than 2 to the power of 63. The range is
  tested before the conversion, because every float in that range has a whole part that fits a word. The test is
  built from comparisons and the conversion runs only on the path where the test holds.
- `clamp` tests the lower bound first, so the lower bound wins when the bounds cross.
- `min`, `max`, `clamp` and `signum` use the existing compare and move instructions of [[Eval Vm Tagged Arith]]. They
  need no new instruction.
- A name the program declares again is not lowered as a kernel. The guard in `emitKernel` rechecks that the name still
  holds the built-in, and a declared name fails the check.

## Excluded functions

`floatFma`, `pow`, `toTextRadix` and `toTextFixed` stay in the evaluator. `emitKernel` and `emitNumericMethod` return
`Nothing` for them, and their regions fall back. [[Eval Vm Tagged Reason]] lists the same exclusions, so the fallback is
named by the right reason.

## Failures and negative logic

- A name that is not a kernel, or a method that has no lowering for the receiver's kind, gives `Nothing`, and the
  region falls back.
- An argument of the wrong kind gives `Nothing`. The lowering does not convert a value to make it fit.
- A value that is not a number, or a conversion outside the word range, is not an error here. It follows the
  evaluator's answer, which is `None` for `toInt` and the saturated or non-number result of the instruction for the
  others. See [[pudu_vm_math]].

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Variant]],
[[Eval Vm Tagged Arith]] and [[Eval Env]]. Consumed by [[Eval Vm Tagged Emit]] and [[Eval Vm Tagged Aggregate]].

## Resolved Grill Log

Resolved 2026-12-26, refs #1418.

- **Q:** Why does MATH call the platform library and not a new implementation? **A:** The evaluator calls the same library
  function, so a loop and the evaluator return the same bits. A separate implementation could differ in the last bit.
- **Q:** Why test the range of `toInt` before the conversion? **A:** A conversion outside the range has no defined word.
  Every float that passes the test has a whole part that fits a word, so the test decides the answer alone.
- **Q:** Why does `clamp` test the lower bound first? **A:** When the bounds cross, both tests can hold. Testing the lower
  bound first makes the lower bound the answer, which is what the evaluator returns.
- **Q:** Why do `min`, `max`, `clamp` and `signum` need no instruction of their own? **A:** They are compositions of
  compare and move, which exist already. A new instruction would add a case to the generator without a gain.
- **Q:** Why does a redeclared name not lower? **A:** The program's declaration is the one the evaluator runs. The guard
  rechecks the held built-in, so a declared name is left to the evaluator.
- **Q:** Why are `floatFma`, `pow`, `toTextRadix` and `toTextFixed` left to the evaluator? **A:** They are not lowered by
  this change. A region that calls one runs in the evaluator, which gives the answer the program defines.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Aggregate]] · [[Eval Vm Tagged Call]] · [[Test Eval Float Function]] · [[src/Pudu/Eval/_MOC]]
