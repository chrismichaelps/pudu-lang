---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Check/Argument.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, types, calls]
aliases: [Type Check Argument]
---

# Type Check Argument

## Purpose and interface

`checkArguments` types the arguments of a call against the callee's declared parameter
types. It answers the argument types in written order.

## Algorithm

When no argument is a function literal with an unwritten parameter type, the arguments are
checked left to right as written.

Otherwise the other arguments are checked first. `learnFrom` gives the callee's open type
variables what those arguments show. Each function literal is then checked with the callee's
input types given to its unwritten parameters before its body is read. In
`ws.map(fn(w) => w.length())`, `w` is `Str` while the body is checked.

`learnFrom` only fills open variables and never reports a mismatch. `callType` still compares
every argument once.

## Negative logic

- `learnFrom` never reports a mismatch and never replaces a variable already solved.
- No argument's type is read from the caller's context. Only the callee's declared type and
  the same call's other arguments take part.

## Grill Log

- **Q:** Why not check left to right always? **A:** A `xs.reduce(fn(acc, x) => ..., 0)` states
  the accumulator's type in its second argument, so a literal written first has no parameter
  type to read.
- **Q:** Does this use information from callers? **A:** No. It uses only the callee's declared
  type and the same call's arguments.

## Referenced by

[[Type Check]] · [[Type Check Expression]] · [[Type Check Member Spec]] · [[src/Pudu/Type/_MOC]]
