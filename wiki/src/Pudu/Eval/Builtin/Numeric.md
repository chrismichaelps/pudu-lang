---
type: module
path: "@root/src/Pudu/Eval/Builtin/Numeric.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.9
tags: [module, medium, runtime]
aliases: [Eval Builtin Numeric]
---

# Eval Builtin Numeric

## Purpose

Implement decimal primitives, numeric conversions across integer bit-width boundaries, and Unicode scalar character conversions.

## Interface

```haskell
isDecimalBuiltin :: Builtin -> Bool
callDecimal :: Span -> Builtin -> [Value] -> Evaluator Value
callConvertInteger :: Span -> [Text] -> [Value] -> Evaluator Value
callCharFromCode :: Span -> [Value] -> Evaluator Value
callCharMethod :: Span -> CharMethod -> Value -> [Value] -> Evaluator Value
```

## Governance

- Decimal operations enforce precision and rounding mode codes (`Std.Decimal.Rounding`). Half-even rounding is the default unbiased mode.
- Integer boundary conversions (`convertInteger[T]`) return `Option::None` if the target width cannot represent the value without overflow or truncation.
- Unicode character decoding rejects surrogate pairs (0xD800–0xDFFF) and code points exceeding 0x10FFFF, returning `Option::None`.

## Linkage

- **Requires:** `Pudu.DecimalLiteral`, `Pudu.FloatLiteral`, `Pudu.IntegerLiteral`, `Pudu.Eval.Env`, `Pudu.Eval.Value`, `Pudu.Source`.
- **Consumed by:** `Pudu.Eval.Builtin`.

## Negative Logic (Prohibited Paths)

- No silent truncation or wrapping on integer conversions: bit masks must be explicitly supplied by the caller if low-bit truncation is intended.
- No float parsing inside decimal operations; decimal parsing strictly preserves decimal digits.

## Grill Log

- **Q:** Why group decimals, integer conversion, and character conversions into `Numeric`? **A:** These operations form the language's scalar representation and conversion boundary (~115 lines) operating between host numeric primitives, bit-widths, and Unicode codepoints.

The untyped convertInteger refusal reads its wording from Pudu.Diagnostic.Evaluation. (#633)
## Binary64 kernels

`callFloatKernel` dispatches on `floatKernelShape`: one, two or three Float64 arguments to
[[Runtime Float Kernels]], a bit cast between Float64 and UInt64, or a conversion: `IntToFloat`
rounds to nearest with ties to even; `FloatToInt` truncates toward zero and answers `None` for
NaN, infinities and values outside the signed 64-bit range. Results are Float64. A word
outside UInt64 or a non-float argument aborts with E7012, reachable only by an unchecked call.
Grill Log — **Q:** keep the input width? **A:** No; every kernel is typed Float64 to Float64.

## Whole numbers Int can hold (#803)

`decimalToInt` answers `Some` only for a whole number `Int` can hold, and
`None` otherwise, as its `Option[Int]` type promises. Resolved Grill Log:
before, a whole decimal past Int's range was wrapped with `intOf` unchecked
and failed on first use; the UsesDecimal fixture checks Int's
largest value and the one past it.
`None` otherwise, as its `Option[Int]` type promises; the same change is on
dev through #803. Resolved Grill Log: native code cannot hold a larger
`Int`, so both evaluators and native agree only with the check.

## Referenced by

[[Eval Builtin]] · [[Eval Call]] · [[Runtime Float Kernels]]
