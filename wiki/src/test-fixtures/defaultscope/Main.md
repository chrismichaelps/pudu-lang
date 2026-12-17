---
type: module
path: "@root/test-fixtures/defaultscope/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, default, scope]
aliases: [Default Scope Main]
---

# Default Scope Main

## Purpose and interface

Executable fixture for default argument values across modules. `main` declares a local `FILL` of `"caller"` and
imports `pad` from `Scope.Pad`. It returns `pad("ab") + pad("cd", "!")`, which should be `"ab."` followed by `"cd!"`,
so `"ab.cd!"`. The first call uses the default, which is resolved in the module that declares `pad`.

## Grill Log

- **Q:** Why does the caller declare a `FILL` of its own? **A:** The default must resolve against the constant of
  the module that declares the function, not the caller's constant of the same name. The caller's `caller` value
  would show in the output if the lookup were wrong.

## Referenced by

defaultscope/Scope/Pad
