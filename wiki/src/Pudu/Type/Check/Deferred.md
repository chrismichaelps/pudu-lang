---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Check/Deferred.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, types, methods]
aliases: [Type Check Deferred]
---

# Type Check Deferred

## Purpose and interface

A member read on a value whose type is still open is queued rather than answered. Each queued
entry keeps its span, receiver, member name, and result type.

## Algorithm

`settleMembers` looks again at every queued member. A member whose receiver has settled is typed
exactly as an immediate lookup would type it, and the arguments already given to it are compared
with its parameters. The pass repeats while any member settles.

`requireMembers` runs at the end of each top-level declaration. Each member still waiting is
reported with `E3120`, whose help asks for the parameter's or binding's type.

A queued method that takes `self: &mut Self` is refused with `E3083`, because the receiver's place
is no longer at hand when the member settles.

## Negative logic

- A queued member is never answered with a guessed receiver type.
- A member still waiting at the end of a top-level declaration is not accepted silently.

## Grill Log

- **Q:** Can queueing change an answer? **A:** No. A member typed immediately gets the same type
  when it is looked at later, since settling only fills open variables.
- **Q:** Why report instead of accepting? **A:** An open receiver has settlings that have the
  member and settlings that do not. Accepting it would pick one without evidence.
- **Q:** Why at the top-level declaration rather than each nested function? **A:** A nested
  function may use an enclosing function's value whose type settles later.

## Referenced by

[[Type Check]] · [[Type Check Argument]] · [[Type Check Member Spec]] · [[src/Pudu/Type/_MOC]]
