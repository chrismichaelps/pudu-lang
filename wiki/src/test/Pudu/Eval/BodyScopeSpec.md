---
type: module
path: "@root/test/Pudu/Eval/BodyScopeSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Body Scope]
---

# Test Eval Body Scope

## Purpose and interface

Property suite for the scope of an inlined body and of a self-calling function in the register VM
([[Eval Vm Tagged Call]], [[Eval Vm Tagged Function]]). It covers the fix for #1353, where a helper was
looked up in the module holding the loop instead of the module declaring the function.

## Algorithm and invariants

- A loop that calls a function of another module uses the helper of that module, not the helper of the same
  name in the loop's module.
- A self-calling function imported from another module uses the helper of its own module.
- An imported function whose helper shares its name with the self-calling function that calls it reads the
  helper in its own module.
- Two closures share one body and capture different functions; each call returns what its own closure captured.
- Each property is run with the register VM on and with it off, on compiled bodies, and once more with bodies walked by the tree walker (`PUDU_EVAL=tree`, VM off). Every run must give the same answer.
- Bindings that last one turn: a `for` binder and a destructuring `let` inside it, nested loops with `continue`, a `while let` and a `loop` with `break`, a `return` from inside a loop, and closures that capture each turn's binder give the same answer in every mode.
- Calls enter with witnesses, defaults, borrows and early answers: a method reached through a type witness, a default argument, a `&mut` borrow, a `?` that returns early, and a function value passed as an argument give the same answer in every mode.
- A destructuring `let` whose pattern does not match its value fails with `E7013` in every mode, with the same diagnostic in each.
- A method called through a value of an imported type runs with the helpers of the module that declares it.
- A call and a constant written after an imported module's name, `Far.viaHelper(0)` and `Far.STEP`, are read as
  paths and give the same answer with the VM on and off.
- A value whose name is capitalized keeps its own members, so `TABLE.length()` is a member call, not a path.
- A failure raised inside a function called through a module's name is reported once, with the same diagnostic
  whether the VM is off or on.

Resolved 2026-12-25, refs #1358: the module name in the test is a path, not a binding, so the spec reads the
owner in each case the rule separates.

## Failures and negative logic

A property fails when the VM answer differs from the answer with the VM off, or when a name in an imported body
resolves in the calling module.

## Grill Log

- 2026-12-25 **Q:** Why also run the programs with bodies walked by the tree walker? **A:** Entering a body
  now has a compiled path and a walked path, and a body that the VM does not compile is walked. A run with
  the VM off alone never reaches the walker for bodies the VM would otherwise compile, so a difference
  between the two could go unseen. Each property is therefore checked in all three modes, and every mode
  must give the same answer. Resolved 2026-12-25, refs #1369.

## Referenced by

[[Eval Vm Tagged Call]] · [[Eval Vm Tagged Function]] · [[src/Pudu/Eval/_MOC]]
