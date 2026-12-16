---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Lower/Kernel/Shape.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Kernel Shape]
---
# Compiler Lower Kernel Shape

Export the description of a kernel builtin: its operands, its guards and how
its answer is formed. [[Compiler Lower Kernel]], [[Compiler Lower Kernel Host]]
and [[Compiler Lower Kernel Lanes]] build their tables from it.

## Resolved Grill Log

The description is data, so the direct call and the callable body of a
builtin are one builder over one row.

## Guards

`Guard` has two constructors. `Guard` holds a refusal and a code and message
pair; a refusal with no help line stops the call with that code and message
alone. `HelpedGuard` also carries a help text. Its refusal stops the call with
the same code, message and help that the interpreter prints, so the native
refusal ends with the same "= help:" line. Only refusals that mirror checked
arithmetic use `HelpedGuard`; every other guard keeps `Guard`.

## Required answers (#935)

`Required` holds the kernel call and the diagnostic to raise if its return
box is absent. Lowering reads the held box once and uses the same direct-call
or caller-blame rule as other guarded kernels.

## Grill Log

- **Q:** What does a kernel answer when its box is absent?
  **A:** The call stops with the code and message the description gives. No value is invented for an answer that was not produced.
- **Q:** Which answer forms does a host call take?
  **A:** Four: a Result of the answer, a Result of an Option for calls that may find nothing, an Option for calls that cannot fail, and unit for calls run only for their effect.
- **Q:** Why a separate constructor rather than a help field on every guard?
  **A:** Existing guards have no interpreter help line. A separate constructor keeps them unchanged and lets only refusals that mirror checked arithmetic carry help.

## Referenced by

[[Compiler Lower Kernel]] · [[Compiler Lower Kernel Host]] · [[Compiler Lower Kernel Lanes]]
