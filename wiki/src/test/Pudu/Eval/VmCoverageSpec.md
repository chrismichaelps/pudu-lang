---
type: module
path: "@root/test/Pudu/Eval/VmCoverageSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Eval Vm Coverage Tests]
---

# Eval Vm Coverage Tests

## Purpose and interface

Differential spec for the register VM coverage in [[VM-COVERAGE]]. It runs each program twice: once with the
register VMs enabled, and once with `PUDU_VM=off`, which keeps every loop on the evaluator. It compares the
two outcomes.

## Algorithm and invariants

- The comparison is between a run with the VMs on and a run with `PUDU_VM=off`, both through `runCounted` in
  [[Evaluator]]. The setting is the `envVm` field of [[Eval Env]].
- Each program must give the same value, or the same diagnostics with the same spans, under both settings.
- A program that falls back under the VM setting is still compared. The fallback must not change the result.

## Failures and negative logic

A program whose value or diagnostics differ between the two settings fails the spec. A spec that does not
run the programs under both settings does not satisfy the comparison, so it is not a pass.

## Dependencies and consumers

Requires [[Eval Vm Tagged]], [[Eval Loop Kernel]], and [[Eval Loop Unboxed]] through the program runs. Uses
the `PUDU_VM` variable through [[Evaluator]].

## Resolved Grill Log

- **Q:** Why compare two full runs instead of checking the VM's result against a fixed expected value? **A:**
  The evaluator is the reference for every loop. A fixed value would only say the VM agrees with what its
  author expected. Running the same program with `PUDU_VM=off` checks the VM against the behaviour that
  already ships.
- **Q:** Why compare diagnostics as well as values? **A:** A region that falls back is required to keep the
  exact `E7002`, `E7004`, and `E7005` diagnostics and spans. A value check alone would pass a VM that reports
  a wrong fault.
- **Q:** Why use the `PUDU_VM` variable rather than a test-only hook? **A:** The switch is the one a user can
  set, so the spec runs the same path a user takes to turn the VMs off. It adds no test-only branch to the
  evaluator.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[VM-COVERAGE]] · [[Eval Vm Tagged]] · [[src/Pudu/Eval/_MOC]]
