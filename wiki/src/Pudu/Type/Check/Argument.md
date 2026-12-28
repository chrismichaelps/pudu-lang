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

Otherwise the other arguments are checked first. What they show about the callee's type
parameters is kept in a separate table, used only for hints ([[Type Check Hint]]). Nothing is
unified before the call is. Each function literal is then checked after those arguments. Its
unwritten parameter takes the table's input type only when a read of that parameter needs the
type. In `ws.map(fn(w) => w.length())`, the read `w.length()` needs `w`, so `w` is `Str` while
the body is checked.

`callType` compares every argument against the callee's parameters once, after the table has
been filled. That comparison is the only place where the call unifies its arguments.

## Negative logic

- The table never reports a mismatch and never changes a type the call has not yet unified.
- No argument's type is read from the caller's context. Only the callee's declared type and
  the same call's other arguments take part.

## Grill Log

- **Q:** Why not check left to right always? **A:** A `xs.reduce(fn(acc, x) => ..., 0)` states
  the accumulator's type in its second argument, so a literal written first has no parameter
  type to read.
- **Q:** Does this use information from callers? **A:** No. It uses only the callee's declared
  type and the same call's arguments.
- **Q:** Why keep the hints in a separate table rather than unify the other arguments first?
  **A:** Unifying early would fix a callee variable from one argument before the call's own
  comparison runs, so a wrong argument would surface as an error inside the literal's body. The
  table supplies types only to reads, and `callType` still decides every unification.

## Referenced by

[[Type Check]] · [[Type Check Expression]] · [[Type Check Deferred]] · [[Type Check Hint]] · [[Type Check Member Spec]] · [[src/Pudu/Type/_MOC]]
