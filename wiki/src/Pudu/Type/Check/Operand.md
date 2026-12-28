---
type: module
path: "@root/src/Pudu/Type/Check/Operand.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, semantics, operators]
aliases: [Type Check Operand]
---

# Type Check Operand

## Purpose

State which types each operator is defined on, and refuse every other operand with `E3119` before the program runs.

## Interface

```
data OperandClass = Integers | Numbers | Joinable | Ordered
data Verdict = Admitted | Undecided | Refused
operandClasses :: Map Text OperandClass
classVerdict :: OperandClass -> Type -> Verdict
requireOperand :: Span -> Text -> Type -> Checker Type
finishOperands :: Checker ()
```

| class | operators | operands |
|---|---|---|
| `Joinable` | `+` | every number, `Str` |
| `Numbers` | `-` `*` `/`, unary `-` | integers, `BigInt`, floats, `Decimal` |
| `Integers` | `%`, the wrapping and saturating forms, the shifts, `&` `\|` `^` `~` | integers, `BigInt` |
| `Ordered` | `<` `<=` `>` `>=` | every number, `Str`, `Char`, `Bool`, tuples of values that have an order |

- `==` and `!=` are defined on every type and belong to no class.
- `classVerdict` judges a type with what inference already knows. A borrow is judged as what it borrows. A type variable, a type parameter, an applied type and a dynamic type are `Undecided`.
- `requireOperand` answers the operand's type when it is admitted, keeps the use in [[Type Env]] when it is undecided, and reports and answers `ErrorType` when it is refused, so one mistake is reported once.
- `finishOperands` judges the kept uses once, after inference has settled the integer literals. [[Type Check Deferred]] calls it.

## Invariants

- The classes are the operand sets both backends implement. An operand admitted here runs, and one refused here would have stopped the program, but for the constructor case in the Grill Log.
- Judging an operand never informs inference, so an undecided use needs one later look and no waiting loop.
- `Admitted` and `Refused` are final: learning more about a type cannot change either.
- A member of an ordered tuple may be of any type that neither is nor holds a function. A container of functions may be empty, so its type alone leaves the answer undecided.
- Both operands unify first, so a mismatched pair is `E3001` and not also `E3119`.
- An operand still undecided at the end belongs to a type parameter. The operation is then judged when it runs, with `E7001`.

## Grill Log

- **Q:** Why classes rather than a rule per operator? **A:** Four sets of types cover every operator, so an operator is one row naming its class. _Rejected:_ a branch per operator, which let the arithmetic operators go unchecked while the bitwise ones were checked.
- **Q:** Why three answers and not two? **A:** `let double = fn(n) { n + n }` reaches the operator before `n` has a type. Refusing it is wrong, and admitting it for good lets a later `double(true)` through. The third answer keeps the use until its type is known. _Rejected:_ judging only at the end, which reports the consequences of a mistake before the mistake.
- **Q:** Is having one type enough for `+`? **A:** No. `true + true` has operands of one type and no meaning. The rule and its agreement with evaluation were stated and proved apart from this repository before the module was written.
- **Q:** Why is a type parameter left undecided rather than refused? **A:** A function over `T` that is called with integers is well typed, and refusing it would reject programs that run. _Rejected for now:_ requiring a bound for the operators a body uses. The standard library has few such functions and most already name the bound, so this can be tightened as its own change.
- **Q:** Why refuse by default? **A:** A list of refused shapes admits any type form nobody added to it. Naming the admitted types means a new form is refused until it is given an operation.
- **Q:** Why refuse an order on constructors held as functions, `A.Start < A.Stop`, which used to run? **A:** Their type is a function type, and the same comparison on any other function stops the program. The type cannot tell the two apart, so neither has an order. Equality stays defined on both.
- **Q:** Why does a `Bool` operand of a bitwise operator get its own help? **A:** The writer almost always meant the logical operator, so the help names it: `||`, `&&`, `!=` or `!`.

## Dependencies and consumers

- **Requires:** [[Type Env]], [[Type Unify]], [[Type Value]], [[Semantic Prelude]].
- **Consumed by:** [[Type Check Rule]], [[Type Check Deferred]].

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check Rule]] · [[Type Check Operand Spec]]
