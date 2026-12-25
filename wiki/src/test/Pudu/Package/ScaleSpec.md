---
type: module
path: "@root/test/Pudu/Package/ScaleSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, package]
aliases: [Package Scale Spec]
---

# Package Scale Spec

## Purpose and interface

Tests that package resolution and installation stay correct as the graph grows, and that the lock is
trusted, verified, and reused. The spec checks that:

- the solver answers what an exhaustive search answers on small random graphs
- packages unrelated to a conflict add no work
- a locked release is used without asking for the release list, and the list is asked for when it does
  not fit
- a release with a dependency by repository or path is refused by name
- a lock checksum that differs stops the install, and an update records it anew
- two path dependencies sharing a third give one package
- a cycle of path dependencies names its members
- a machine's line-ending setting does not change a digest
- a damaged clone is replaced
- several installs sharing an empty cache all succeed
- only the project may name a recent package release; a dependency's requirement is refused a release
  younger than the minimum release age, exact or not
- a package held by a repository answers release requirements in any order

## Grill Log

- **Q:** Compare with a second solver? **A:** Yes, a short exhaustive one kept in the test. _Rationale:_
  skipping choices must not lose an answer. _Rejected:_ examples only.

Resolved Grill Log: behaviour covered by `test/Pudu/Package/ScaleSpec.hs`.

## Referenced by

[[Test Suite Map]]
