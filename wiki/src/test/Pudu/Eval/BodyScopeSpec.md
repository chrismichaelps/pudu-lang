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
- Each property is run with the register VM on and with it off, and both runs must give the same answer.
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

## Referenced by

[[Eval Vm Tagged Call]] · [[Eval Vm Tagged Function]] · [[src/Pudu/Eval/_MOC]]
