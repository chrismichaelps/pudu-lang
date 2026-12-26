---
type: module
path: "@root/src/Pudu/Type/Check/Expression/Control.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.6
depth_status: MEDIUM
coupling: 4.0
interface_stability: 0.8
tags: [module, medium, semantics]
aliases: [Type Check Expression Control]
---

# Type Check Expression Control

## Purpose

Check control flow branches, match arms, lambda functions, and loop stack context for expressions. Assignment and lending rules are [[Check Place]]'s.

## Interface

```haskell
checkArms
  :: (Located Expression -> Checker Type)
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Type
  -> [Located MatchArm]
  -> Checker Type

joinTypes :: [(Span, Type)] -> Checker Type

answerSpan :: Located Expression -> Span

lambdaType
  :: (Located Parameter -> Checker Type)
  -> (Located Block -> Checker Type)
  -> (Located Expression -> Checker Type)
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Function
  -> Checker Type

aroundLoop :: Maybe (Located Text) -> Type -> Bool -> Checker a -> Checker Bool

literalIndex :: Located Expression -> Maybe Integer
```

### Governance

- Extracted from `Pudu.Type.Check.Expression` to maintain source files strictly under 500 lines.
- `checkArms` validates arm pattern bindings, arm guards, arm bodies, and unifies all arm results into a single common type while reporting exhaustiveness and redundancy at expression boundaries.
- `joinTypes` gives one type to several places, each with the span where it is written. The first place fixes the type; the first place that disagrees with the places before it is reported at its own span. With no places it answers a fresh inference variable.
- `answerSpan` gives the span that a branch or element answers with: a block's last expression, followed through nested blocks, else the whole expression. A disagreement is reported there, so the reader is pointed at the answer that changes.
- `lambdaType` verifies closure parameter bindings, closure body evaluation (either block or expression body), and returns a non-generalized `FunctionTypeValue`; it asks [[Check Place]] to check its parameter and result types and to remember parameters written without a type.
- `aroundLoop` manages loop context entry and exit on the type environment's loop stack, tracking break statements and carries.
- `literalIndex` parses constant integer expressions for tuple and nominal element index lookups.

### Linkage

- **Requires:** [[Type Env]], [[Type Unify]], [[Type Value]], [[Type Formation]], [[Type Check Pattern]], Frontend Syntax Tree.
- **Consumed by:** [[Type Check Expression]].

## Algorithm

- Match arm checking uses `bindPattern` to introduce arm patterns in a local type scope, unifies guards against boolean type, checks arm bodies, and folds unification over all arm results.
- Lambda typing checks parameters via passed checkers, forms return types, binds `self`, and unifies actual body type with declared or inferred return.

## Negative Logic (Prohibited Paths)

- No direct import of [[Type Check Expression]]; recursive checking is passed via higher-order functions to preserve strict DAG layering.
- No generalisation of lambda signatures; closures are fixed at their introduction point.

## Grill Log

- **Q:** Does a closure body mark its own result position? **A:** Yes; its tail answers the
  closure, not the enclosing function, for [[Check Propagation]].

- **Q:** Why pass recursive checkers (`Located Expression -> Checker Type`, etc.) rather than importing `CheckSurroundings` or `Expression`? **A:** Because `Pudu.Type.Check.Expression` imports `Control`. Passing function runners decouples control construct checking from expression coordination and prevents circular imports without `.hs-boot`.
- **Q:** Why group match arms, lambdas, loops, and captured assignments together in `Control`? **A:** These represent the non-trivial control and scope boundaries of expressions (arms, closure scopes, loop labels/carries, and write guards). Moving them leaves `Expression.hs` as a clear, focused AST dispatcher well below 400 lines.

- **Q:** Refuse an assignment through a reference at check time rather than implement it before the first release? **A:** Refuse it. _Rationale:_ references evaluate to the value they name, so storing through one needs a place model the evaluator does not have, and a program that checks and then stops on a documented form is worse than a clear refusal. No committed program assigned to a field, an element, or through a dereference. _Rejected:_ leaving the run-time `E7001` as the only report; a partial place model for fields alone.

- **Q:** Where is a disagreeing branch reported? **A:** At the answer that disagrees, because the reader changes that place; the whole match says nothing about which arm is wrong. Resolved.

## Referenced by

[[Type Check Expression]] · [[src/Pudu/Type/_MOC]]

## Lambda input types (#1255, #1256)

`lambdaType` takes the input types its context gives and binds them to parameters written without a type. The body is checked after those bindings exist, so a parameter's type is known when its uses are read.

Resolved Grill Log. A literal's unwritten parameter types come from the function it is passed to, because that is the only place the answer is written, and the literal is still not generalized.
