---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/ComptimeDependencies.hs"
fidelity: Active
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, derive, cache, graph]
aliases: [Compile-Time Dependency Closure]
---

# Compile-Time Dependency Closure

## Purpose and interface

`readsSource :: Module -> Bool` tells whether a module's expansion or folding reads the text of the
modules it imports. The answer is true when the module has a constant initializer, a derive
definition, an inline request or an external derive request. The module exports nothing else. The
set of modules whose text a check observes is computed by [[Compiler Reach]].

## Algorithm and invariants

The answer comes from the module's declaration headers. Ordinary bodies are not walked. The function
performs no IO, checking or expansion, and it reads one module at a time.

## Negative logic and edge cases

Pure ordinary functions may run during folding, so a module is not judged only by its marked
compile-time bodies. Imported helpers may call other imported helpers or values indirectly, so the
imports of a reading module are reached through [[Compiler Reach]] rather than inspected here. A
module whose expansion or folding does not read text is keyed by the interface keys of the modules it
reaches.

## Grill Log

- **Q:** Only fingerprint marked compile-time function bodies? **A:** Include the source closure of
  actual expansion/folding roots. _Rationale:_ ordinary pure calls already fold. _Rejected:_ stale
  frozen consumers or hashing every runtime body in every graph regardless of compile-time work.
- **Q:** Restrict closure to direct imports? **A:** Follow transitive edges. _Rejected:_ missing
  helper-to-helper dependencies or unbounded cycle recursion.
- **Q:** Re-run resolution to find possible callees? **A:** Use conservative imports at this boundary.
  _Rejected:_ a second partial name resolver that misses higher-order/private calls. Exact dependencies
  can refine misses later.
- **Q (2026-12-24):** Keep the transitive closure in this module? **A:** No. The closure now follows
  the modules a check observes, including modules reached through mentioned names, and [[Compiler
  Reach]] computes it once per program. This module answers only whether one module reads its
  imports' text. _Rejected:_ a per-module import walk, which misses modules reached by bare names.

## Linkage and references

Requires [[Syntax Tree]] and [[Syntax Name]]. Referenced by [[Compiler Reach]], [[Compiler Program]]
and [[Compiler Cache]].

## Referenced by

[[Compiler Cache]] · [[Compiler Program]] · [[Compiler Reach]] · [[Program Compiler Module Map]] · [[Pudu Cabal Manifest]] · [[Derive Cache Spec]] · [[src/Pudu/Compiler/_MOC]]
