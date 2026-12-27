---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Outside.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, testing]
aliases: [Eval Outside]
---

# Eval Outside

## Purpose and interface

Say whether a run learned anything from outside its program. `forgetOutside` starts watching, `noteOutside` records that an operation reached outside, and `reachedOutside` answers. `repeatable` lists the effects that do the same each time a program performs them.

## Algorithm and invariants

[[Eval Effect]] notes every effect that `repeatable` does not list. A foreign call and the start of a thread always note. The list holds writing to the two standard streams, compression, catching a failure, the platform's separators, and cells, atomics and locks. Nothing that waits for a time is on it.

A program is a tree of questions to the machine with an answer at each end. A run that asked nothing reached its answer without a reply from outside, so it does the same whatever the replies would be. This is proven for the tree model with the replies left arbitrary; that the list holds only effects without a reply is a matter of reading it.

The note is one for the process, so watched runs take turns.

## Grill Log

- **Q:** Decide from the text of the program instead? **A:** No. _Rationale:_ a suite that imports a module with one function that reads a file would never be remembered, though it does not call it. What a run did is exact, and with no reply from outside it could not have done anything else. _Rejected:_ following the names a program mentions.
- **Q:** List what reaches outside? **A:** List what does not. _Rationale:_ an effect added later counts as reaching outside until someone decides otherwise. _Rejected:_ a deny-list.
- **Q:** Are locks repeatable? **A:** Yes, since a program without a second thread always finds them as it left them, and starting one is noted. _Rejected:_ leaving them out, which would exclude every suite that keeps a cell.

Resolved Grill Log: behaviour covered by `test/Pudu/Cli/TestRunSpec.hs` and `test/test_memory.py`.

## Referenced by

[[Pudu CLI Test Run]] · [[Eval Effect]] · [[src/Pudu/Eval/_MOC]]
