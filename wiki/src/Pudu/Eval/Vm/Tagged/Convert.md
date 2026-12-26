---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Convert.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Convert]
---

# Eval Vm Tagged Convert

## Purpose and interface

Layer 3 lowering of `convertInteger[T](value)` inside a loop. The conversion answers `Some` of the value in the target kind when the value fits that kind, and `None` when it does not. It imports [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Reason]], and [[Eval Vm Tagged Variant]], and [[Eval Env]] for the lookup of the name.

| Function | Role |
|---|---|
| `emitConvert` | the conversion of one argument to a target integer kind, as a variant of `Option`; falls back when the name is not the built-in |
| `testsOf` | the bounds a value of one range is tested against to fit another range |
| `fits` | the register that holds whether a value passes every bound |

## Representation

Every integer kind up to 64 bits keeps its value in the slot, extended to 64 bits. A conversion therefore copies the
slot. A widening, where the target range holds every value of the source, tests nothing and answers `Some` of the
copy. Any other conversion compares the slot with one or two bounds, and builds `None` when a bound fails.

An unsigned 64-bit value past the signed range reads as a negative number. The lower test `0 <= value` turns such a
value away when the target is signed, or when the target is unsigned and narrower.

## Tests by range

The tests follow from the two ranges. A bound equal to the limit of the source range is not tested.

| Source | Target | Tests |
|---|---|---|
| `Int8` | `Int16`, `Int64`, `Int` | none (widening) |
| `Int16` | `Int8` | `-128 <= value`, `value <= 127` |
| `Int64` or `Int` | `UInt64` | `0 <= value` |
| `Int32` | `UInt32` | `0 <= value` |
| `Int8` | `UInt8` | `0 <= value` |
| `UInt8` | `Int8` | `value <= 127` |
| `UInt64` | `Int64` or `Int` | `0 <= value` |
| `UInt64` | `UInt32` | `0 <= value`, `value <= 4294967295` |

When a conversion has two tests, their two answers are combined with a bitwise AND. A conversion with one test uses
that test's register directly.

## Lowering

The argument is emitted first, with the name held as the built-in so that the argument's own calls see the same
binding. The result is `None` when the argument is not an integer, or when its kind is one the engine does not carry.
With no tests, the result is the `Some` of the argument's register. With tests, the lowering builds a `None` first,
copies its register into a destination, and overwrites it with `Some` only on the fitting path. The jump that leaves a
failed test is patched to the end of the conversion.

## Name holding

The lowering is used only while the name `convertInteger` holds the built-in `ConvertIntegerBuiltin`. The built-in is
recorded as a `Held` name in the inlining state, so a kept plan is checked again when it is reused. A local binding or
a layout entry of the same name keeps the call out of this module, and [[Eval Vm Tagged Emit]] then emits it as an
ordinary call.

## Failures and negative logic

A non-integer argument, an integer kind the engine does not carry, a name that does not hold the built-in, and a
bound pair that `fits` cannot combine each keep the region out. The region then falls back to the evaluator, which
gives the answer. The result of the fallback is the same as the result of the lowering.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Reason]],
[[Eval Vm Tagged Variant]], and [[Eval Env]]. Consumed by [[Eval Vm Tagged Emit]], which calls `emitConvert` for a call
whose callee is the conversion name.

## Resolved Grill Log

Resolved 2026-12-25, refs #1405.

- **Q:** Why no new instruction for the conversion? **A:** The copy, the signed comparison and the building of a
  variant already exist. A conversion is a copy plus at most two comparisons plus one variant, so a new instruction
  would duplicate those three and add a case to every place that reads the instruction set.
- **Q:** Why does `convertedTo` live in [[Eval Vm Tagged Reason]] and not here? **A:** Reason is the lower layer, and
  it must name the same calls when it explains a fallback. If the call were recognised in this module, the reason
  scan and the lowering could name different calls, and `pudu explain` would report a conversion as a reason that
  the lowering accepts.
- **Q:** Why test `0 <= value` for unsigned 64-bit sources? **A:** An unsigned 64-bit value past the signed range is
  stored with its top bit set, and the comparison reads that bit as a sign. The lower test therefore turns those values
  away, which is the answer the evaluator gives for a value out of range of a signed target.

## Tuple parts and array items (#1408, #1409)

The fitting result is built with `someWhen` in [[Eval Vm Tagged Variant]], the helper that `at`, `first` and `last` also use (#1408).

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Test Eval Integer Conversion]] · [[src/Pudu/Eval/_MOC]]
