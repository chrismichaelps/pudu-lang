---
type: module
path: "@root/src/Pudu/Eval/Compile/Operation.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Compile Operation]
---

# Eval Compile Operation

## Purpose and interface

What a binary operator does, chosen once for each site where it is written. [[Eval Compile]] reads the operator's text when it compiles a binary expression and keeps the function that `operationFor` returns; each evaluation of that site then applies the function to the two operand values and does no decoding of the operator.

`operationFor :: Span -> Text -> Value -> Value -> Evaluator Value` takes the operator's span and text, and answers the operation on two values.

| Operator | Two integers | Any other pair |
|---|---|---|
| `+`, `-`, `*` | the operation, checked by `checkedResult` under the meet of the two kinds | `combine` |
| `<`, `<=`, `>`, `>=`, `==`, `!=` | the comparison, giving a `Bool` | `combine` |
| `%` | `rem`, under the meet of the two kinds, when the right operand is not zero | `combine` |
| any other operator | `combine` | `combine` |

`=`, `&&`, `||` and `in` are not operators in this table. Assignment, short-circuit evaluation, and membership are compiled in [[Eval Compile]] itself.

## Algorithm and invariants

- The operator text is read once, when the site is compiled. The returned function holds no reference to the operator's syntax.
- An integer pair gives the answer `combine` gives: the arithmetic result goes through `checkedResult` with the same kind, so an out-of-range result is the same `E7005`, and a comparison of two integers is the comparison of their values.
- A remainder by zero, and every pair that is not two integers, is handed to `combine` with the same arguments, so its value and its diagnostic are `combine`'s.
- The kind of a result is the meet of the two operand kinds, as `combine` takes it, so a literal with a narrower kind meets the wider one the same way on both paths.

## Dependencies and consumers

Requires [[Eval Operator]] for `combine` and `checkedResult`, the checked-operation tags of the arithmetic diagnostics, and the integer kind meet of `Pudu.IntegerLiteral`. Consumed by [[Eval Compile]], in its binary expression branch, and only there.

## Negative logic

- No second table of operators. Every operator that is not in the fast table reaches `combine`.
- No fast answer for an operand pair that is not two integers, and no fast answer for a remainder by zero.
- No decoding of operator text at evaluation time.

## Grill Log

- **Resolved 2026-12-25, refs #1369**
- **Q:** Why choose the operation when the site is compiled? **A:** The operator text is part of the syntax, so it cannot change between evaluations of the site. Choosing once leaves the evaluation with one function call.
- **Q:** Why only integer pairs? **A:** Integers are the operands loops and counters use most, and their result has a checked form that is small to state. Other pairs have rules of their own in `combine`, and sending them there keeps those rules in one place.
- **Q:** Why not copy the whole operator table? **A:** A copy would drift from `combine` the first time one of them changed. _Rejected:_ a second table of every operator.
- **Q:** Why answer a remainder by zero through `combine`? **A:** The refusal and its diagnostic belong to `combine`. The fast path computes only what has a value.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Compile]] · [[Eval Compile Walker]] · [[Eval Operator]]
