---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/CompiledSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, compiler, evaluation]
aliases: [Compiled Spec]
---

# Compiled Spec

## Purpose and interface

Checks that compiled function bodies agree with the tree-walking evaluator. Every runnable
standard-library fixture is evaluated twice, once with the mode variable set to the tree walker and
once set to compiled bodies, and the rendered value and runtime diagnostic codes must match. Fixtures
whose names begin with `Rejects` or `Launch` are skipped, and so are fixtures that read a device
clock.

A second property compiles a thirty-link trait-method chain under a ten-second timeout and requires
the result `30`.

Exports `testCompiledAgreement`.

## Grill Log

- **Q:** Which evaluator is the reference when the two disagree? **A:** The tree walker. The spec
  names each differing fixture, and a difference is treated as a fault in the compiled bodies.
- **Q:** Why is the mode set through an environment variable that is restored afterwards? **A:** The
  evaluator reads its mode from the environment, so the spec sets it around each run and restores the
  previous value in a finaliser, leaving other tests unaffected even when a run throws.

## Referenced by

[[00-INDEX]]
