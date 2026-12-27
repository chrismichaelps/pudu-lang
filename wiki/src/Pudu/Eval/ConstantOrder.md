---
type: module
path: "@root/src/Pudu/Eval/ConstantOrder.hs"
fidelity: Active
domain: "[[Evaluator]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, constants]
aliases: [Eval Constant Order]
---

# Eval Constant Order

## Purpose

Decide the order in which a module's constants are worked out. A constant is worked out after the
constants its initialiser reaches, either by name or through the functions and methods it names.
Declaration order decides everything else.

## Interface

```haskell
initializationOrder :: Set Text -> [Located Declaration] -> [(Text, Located Expression)]
```

`known` holds the names that already have a value, such as constants bound from a folded value
([[Eval Frozen]]). Those are left out of the result.

### Governance

- **A dependency is a reach.** A constant reaches another constant when the other's name appears in
  its initialiser, or in the body of a function or method the initialiser names, transitively.
  Names are collected generously, so an order may respect a dependency that does not exist. That
  costs only a different position in the list.
- **A group that reaches itself keeps source order.** Constants that depend on each other in a cycle
  are emitted together, in the order they were written. Reading one of them while it is still
  unset is refused when it is read, not here.
- **No reordering is done when no constant reads a later one.** The declaration order is returned
  as written, so modules that never use forward references behave exactly as before.
- **Functions are not ordered.** Only constants are returned. Functions and methods are installed
  before any constant runs by [[Eval Install]], so their bodies need no position in this order.

### Linkage

- **Requires:** [[Eval Capture]] (the names an expression and a function reach), [[Syntax Tree]].
- **Consumed by:** [[Eval Install]], which evaluates each constant in the order returned here.

## Algorithm

Collect the pending constants and the names each reaches through the callable table. If no constant
reaches one written after it, return the pending list unchanged. Otherwise compute the strongly
connected components of the reach graph, emit them in dependency order, and within a component
restore source order.

## Negative Logic (Prohibited Paths)

- No evaluation of any expression. The order is computed from syntax alone.
- No constant is dropped because it is unreachable from a function.
- No dependency is inferred from a type or from runtime values.

## Grill Log

- **Q:** Should a function that is only named, never called, count as a reach? **A:** Yes. The
  reach set is an over-approximation by design, as [[Eval Capture]] states, so a name in a body
  always counts.
  _Rationale:_ a missed reach makes a constant read a neighbour before it exists, which fails far
  from its cause. _Rejected:_ tracking which names a body actually executes, which needs evaluation.

- **Q:** What happens to a cycle? **A:** The group is emitted in source order and no error is raised
  here. A constant that really needs itself is refused when it is read.
  _Rationale:_ only the reader knows whether the cycle is taken at run time.

- **Q:** Why is the no-reach case returned unchanged? **A:** So a module without forward references
  keeps its exact prior order, and the strongly connected component pass runs only when needed.
