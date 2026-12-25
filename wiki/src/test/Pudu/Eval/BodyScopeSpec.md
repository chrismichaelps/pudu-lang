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

## Failures and negative logic

A property fails when the VM answer differs from the answer with the VM off, or when a name in an imported body
resolves in the calling module.

## Referenced by

[[Eval Vm Tagged Call]] · [[Eval Vm Tagged Function]] · [[src/Pudu/Eval/_MOC]]
