---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Check/Hint.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, types, calls]
aliases: [Type Check Hint, Type Hint]
---

# Type Check Hint

## Purpose and interface

`knownType` resolves a type for a read. When the type is still open and is an unwritten parameter
of an enclosing function literal, it takes the input type that the literal's call gives that
parameter. The input type comes from the table that [[Type Check Argument]] builds from the other
arguments of the call.

## Algorithm

A hint is taken only when a read needs the type. A parameter that nothing reads through is settled
by the call itself, as an ordinary argument comparison, and no hint is involved.

Widening to `dynamic` and the checks on exclusive references see the same types they saw without
hints. A hint is therefore never a source of a diagnostic that the checks would not give on their own.

## Negative logic

- A hint is taken only for an unwritten parameter. A parameter the literal writes is never hinted.
- Taking a hint unifies the parameter with the input type. A parameter no read asks about is left to the call.

## Grill Log

- **Q:** Why take a hint only when a read needs the type? **A:** Taking it at every mention would
  change what widening to `dynamic` and the exclusive-reference checks see. Taking it at a read keeps
  those checks on the types they saw before hints existed.

## Dependencies and consumers

- **Requires:** [[Type Env]], [[Type Value]].
- **Consumed by:** [[Type Check Argument]], [[Type Check Deferred]].

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check Argument]] · [[Type Check Deferred]] · [[Type Check Member Spec]]
