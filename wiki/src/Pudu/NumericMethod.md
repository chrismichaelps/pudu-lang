---
type: module
path: "@root/src/Pudu/NumericMethod.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, numeric]
aliases: [Numeric Method Identity]
---

# Numeric Method Identity

## Purpose and interface

Layer 0 table of the built-in methods of `Int` and `Float64`, named once (#1218).
The checker, the evaluator and the native lowering each read this table, so they
cannot disagree about which methods exist, what they take or what they answer.
The module depends only on the float kernel identity in
[[Float Kernel Identity]], so it stays below every implementation layer.

```haskell
data NumericReceiver = IntReceiver | FloatReceiver
data NumericMethod                     -- closed, Enum and Bounded; Int methods first
data Operand = OperandInt | OperandFloat | OperandBool | OperandText | OperandOptionInt
numericMethod          :: NumericReceiver -> Text -> Maybe NumericMethod
numericMethodName      :: NumericMethod -> Text
numericMethodNames     :: NumericReceiver -> [Text]
numericReceiverOf      :: NumericMethod -> NumericReceiver
numericMethodSignature :: NumericMethod -> ([Operand], Operand)
numericMethodPrimitive :: NumericMethod -> Text
```

The methods, by receiver:

| Receiver | Method | Arguments | Answer |
|----------|--------|-----------|--------|
| Int | toFloat | none | Float64 |
| Int | abs | none | Int |
| Int | signum | none | Int |
| Int | min | Int | Int |
| Int | max | Int | Int |
| Int | clamp | Int, Int | Int |
| Int | pow | Int | Int |
| Int | toTextRadix | Int | Text |
| Float64 | toInt | none | Option of Int |
| Float64 | roundToInt | none | Option of Int |
| Float64 | floor, ceil, round, roundTiesEven, trunc, abs | none | Float64 |
| Float64 | isNan, isFinite | none | Bool |
| Float64 | toTextFixed | Int | Text |

The receiver of a method is derived from its position in the declaration order:
every Int method is declared before the first Float64 method. Adding a method
therefore keeps its receiver only if it is placed in the right block.

A method that is a float kernel answers under that kernel's prelude name
(`floatFloor`, `floatRoundEven`, `floatAbs`, and so on). Every other method answers
under a primitive name carrying a dot prefix (`int.` or `float.`). No program can
write a dot in a name, so those primitives are reachable only through a method call.

## Grill Log

- **Q:** Why one table rather than a list in each layer? **A:** The checker, evaluator and native lowering would otherwise drift. One enumeration makes a missing or extra method a single edit that every layer sees.
- **Q:** Why do float kernel methods reuse the kernel names? **A:** The kernel names are already the prelude vocabulary. Reusing them means renaming a kernel is one edit, and a method and its kernel cannot disagree.
- **Q:** Why a dot prefix on the other primitives? **A:** A dot cannot appear in a program name, so an internal primitive can never collide with a user-visible function.
- **Q:** Why does the table carry an operand kind rather than a checker type? **A:** The identity layer may not depend on the checker's type representation. The checker maps each operand kind to its own type.

## Referenced by

[[Eval Builtin Numeric Method]] · [[Lower Kernel Numeric]] · [[Backend Runtime Host Numeric]] · [[Float Kernel Identity]] · [[src/Pudu/Type/Check/Rule|Type Check Rule]] · [[src/Pudu/Compiler/Lower/Text|Lower Text]] · [[src/Pudu/Compiler/Lower/Method|Lower Method]] · [[src/Pudu/Eval/Operator/Access|Eval Access]]
