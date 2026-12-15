---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Lower/Scope.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Scope]
---
# Compiler Lower Scope

## Purpose and interface

Exports `lowerScope`, `released`, `leaving` and `leavingLoop`: a task is adopted by the
innermost open scope when made and joined when the scope ends, a `return` leaves,
a loop transfer leaves, or a failure leaves the function.

Export released, lowerScope, leaving and leavingLoop. `lowerScope` lowers
`async with scope { ... }`: the scope opens, its block runs, and the children
left are joined in the order they were made. `released` lets a task go from
the innermost open scope when it is awaited and runs it. `leaving` answers
the joins a `return` owes for every scope open in the function; `leavingLoop`
answers the joins a `break` or `continue` owes for the scopes opened inside
the loop it leaves.

## Resolved Grill Log

A scope is recorded by how many loops were open around it, so a loop transfer
joins exactly the scopes it crosses. A value a way out carries is in hand
before the joins run. A failure that leaves the function joins the same way,
through [[Compiler Lower Try]].

## Grill Log

- **Q:** What happens when a joined child task failed?
  **A:** The joining ends there. Scopes still open around the failed child are joined in turn, and the function answers the failure: as a Result if it declares one, otherwise the program stops, since nothing can carry the failure.
- **Q:** In what order are child tasks joined?
  **A:** In the order they were made, on every way out of the scope: its end, a `return`, a loop transfer, or a failure leaving the function.

## Referenced by

[[Compiler Lower Body]] · [[Compiler Lower Try]] · [[Native Host Scopes]] · [[Native Host Services]]

## Native task result layouts (#956)

Resolved Grill Log: Probe only known compatible failure carriers. Rebuild a selected failure for the enclosing function and preserve join order and mutable loan finals.
