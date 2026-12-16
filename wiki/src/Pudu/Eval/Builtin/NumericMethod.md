---
type: module
path: "@root/src/Pudu/Eval/Builtin/NumericMethod.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, numeric, evaluator]
aliases: [Eval Builtin Numeric Method]
---

# Eval Builtin Numeric Method

## Purpose and interface

Layer 2 applier for the built-in methods of `Int` and `Float64` (#1218). It takes a
method from [[Numeric Method Identity]], the receiver value and the argument values,
and answers the result. A method that is a float kernel runs that kernel through the
shared float kernel call. The integer methods report overflow through the checked
arithmetic path, so a refusal reads the same as an overflowing operator.

```haskell
callNumericMethod :: Span -> NumericMethod -> Value -> [Value] -> Evaluator Value
radixText         :: Integer -> Integer -> Text
fixedDigits       :: Integer -> Double -> Text
```

Behaviour of each method:

- `toFloat`, `toInt`, `roundToInt` and the rounding methods run their float kernel.
  `roundToInt` rounds half away from zero first, then converts; a value outside Int
  answers None.
- `abs` on the least Int refuses through the negation report.
- `signum` answers -1, 0 or 1.
- `clamp(lower, upper)` answers `lower` when the value is below it, otherwise the
  smaller of the value and `upper`. An inverted range therefore answers `lower`.
- `pow(exponent)` answers 1 for an exponent at or below zero. A base of magnitude
  two or more cannot fit past exponent 63, so that case refuses before the power
  is formed. Other overflow refuses through the checked multiply report.
- `toTextRadix(radix)` clamps the radix to 2 through 36, writes lower-case digits,
  and keeps a leading minus for a negative value.
- `toTextFixed(digits)` clamps the digit count to 0 through 64. It rounds the exact
  binary value half to even, so the text agrees with the platform formatter. A
  negative value keeps its sign even when it rounds to zero. NaN, Infinity and
  -Infinity are spelled as `show` spells them.
- A wrong receiver or argument shape aborts with `E7012`.

## Grill Log

- **Q:** Why is the power refused before it is formed when the base is two or more? **A:** Such a base passes 64 bits by exponent 63, so the result is an overflow whatever the exponent. Refusing up front avoids building an enormous intermediate, and the message is the checked multiply report.
- **Q:** Why does `abs` on the least Int refuse? **A:** Its magnitude has no Int result. It uses the same negation report as unary minus, so the two read identically.
- **Q:** Why round the exact binary value for `toTextFixed`? **A:** A formatter rounds the binary value, not a decimal reading of it. Rounding the exact rational gives the same ties: 2.675 lies below its tie and prints 2.67.
- **Q:** Why clamp the radix and digit count instead of refusing? **A:** Out-of-range requests have a defined answer, so a program needs no guard. The clamps are the documented contract.
- **Q:** Why does `roundToInt` reuse the rounding kernel and then the conversion? **A:** Both steps share the rounding rule of `round`, and the Option answer is None exactly when the rounded value has no Int.

## Referenced by

[[Eval Call]] · [[Eval Value]] · [[Eval Access]] · [[Numeric Method Identity]] · [[Eval Builtin Definition]] · [[Diagnostic Arithmetic]]
