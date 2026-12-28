---
type: module
path: "@root/test/Pudu/Compiler/Program/KeptSpec.hs"
fidelity: Active
tags: [module, test, kept]
aliases: [Compiler Program Kept Spec]
---

# Compiler Program Kept Spec

## Purpose and interface

Checks [[Compiler Program Kept]] and `compileProgramSourceKeeping` from [[Compiler Program]]
against fresh compiles of the same program.

## Algorithm and invariants

- A recompile with a kept program answers the same diagnostics, types and dependencies as a
  fresh compile of the same root.
- An edited dependency is noticed: the recompile reflects the new text rather than the kept one.
- A newly added file that shadows an imported module is noticed.
- A changed import list is noticed.
- An `impl` in the root that conflicts with a derived implementation is noticed, because a root
  that declares an `impl` or uses derive is elaborated with the whole graph.
- A program with an error is not kept, so no later compile reuses its modules.
- An implementation the root derives leaves with it: once the root stops asking for the derive,
  the implementation is gone, and a fresh compile and a kept compile agree on that.
- Only the entry module may bind a name again. The test compiles a root whose function `again` binds
  `n` twice, with the rebinding setting named as the entry (`Just "again"`), and finds no E-codes. A root
  that imports `Twice`, a module whose `again` binds `n` twice, gets exactly one E2001: the rebinding
  setting is cleared for imported modules, so the file rule refuses the repeated binding there.

## Referenced by

[[Compiler Program Kept]] · [[Compiler Program]] · [[Program Test Common]]
