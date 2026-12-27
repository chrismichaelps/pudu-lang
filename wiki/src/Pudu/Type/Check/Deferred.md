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

A read of a value whose type is still open is queued rather than answered. Each queued entry
keeps its span, receiver, the operands of the read, and its result type. The kinds of queued
read are `member`, `index`, `iteration` and `join`. Each kind has one rule, `waitRule`, a factory
from the kind to what to do when the receiver settles and what to do when nothing settles it.

## Algorithm

`settleWaits` types every queued read whose receiver has settled, using the rule for its kind,
and repeats while any settles. A settled member is typed exactly as an immediate lookup would type
it, and the arguments already given to it are compared with its parameters. A queued call is checked
as a call written in place would be. An integer literal used by a queued read is not defaulted to
`Int` until that read settles. An integer literal beside a queued read is also not settled early by
a member read on it.

`settleWaits` runs at the end of every function body and every declaration. It runs again at the
end of the module, because a declaration's unwritten result or parameter type may be settled by a
later declaration.

`finishWaits` runs once, at the end of the module. It settles and finalizes integer literals until
nothing changes, then applies the assumptions: an open index is `Int`, and an open joined element is
`Str`. The operands kept while their type was open are then judged by `finishOperands` in
[[Type Check Operand]]. It then reports the warning `W3008` (rule `unknown-receiver`) for each member still open. `W3008`
is not reported when the module already has an error, because the earlier error is usually why the
type is open.

A queued read keeps where it was written: the names, closures and unsafe regions around it. A queued
method that takes `self: &mut Self` is judged there, with the same place rule as a method whose
receiver is known, so a local declared with `var` may be changed and a parameter or captured name
may not (`E3078`, `E3076`). Reading such a method without calling it is `E3122`.

## Negative logic

- A queued read is never answered with a guessed receiver type.
- A member still waiting at the end of the module is flagged with the warning `W3008` rather than
  accepted silently. The only exception is a module that already has an error.

## Grill Log

- **Q:** Can queueing change an answer? **A:** No. A member typed immediately gets the same type
  when it is looked at later, since settling only fills open variables.
- **Q:** Why a warning rather than an error? **A:** a function nothing calls, or a library helper with
  an unwritten parameter, has no use that settles the receiver, and it runs correctly for the values
  it is later given; the warning names what is unchecked and writing the type settles it.
- **Q:** Why at the end of the module rather than each declaration? **A:** A declaration's unwritten
  result or parameter type may be settled by a later declaration, so `W3008` waits until no later
  declaration can settle it.
- **Q:** Why are the assumptions applied only in `finishWaits`? **A:** `Int` for an open index and
  `Str` for an open joined element are the last resort. They run after integer literals have
  settled, so they cannot decide a type that a later read would have settled.

## Referenced by

[[Type Check]] · [[Type Check Argument]] · [[Type Check Hint]] · [[Type Check Member Spec]] · [[src/Pudu/Type/_MOC]]
