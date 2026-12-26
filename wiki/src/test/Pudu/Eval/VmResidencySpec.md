---
type: module
path: "@root/test/Pudu/Eval/VmResidencySpec.hs"
fidelity: Active
tags: [module, test, runtime, vm]
aliases: [Eval Vm Residency Tests]
---

# Eval Vm Residency Tests

## Purpose and interface

`vmResidencyProperties` holds one property: "vm residency: every corpus loop runs inside a register VM". The
corpus is a list of shapes. Each shape is a program whose loops repeat `{N}` times. A shape runs with the
register VMs on at 200 and at 400 iterations, and once at 400 with `PUDU_VM=off` as the reference. The runs
use `withVm` from [[Eval Vm Coverage Tests]] and the tallied program runner in [[Eval Program]].

## Algorithm and invariants

- A shape is resident when at least one loop entry or function call ran on a register VM (`loop ran: machine-word
  vm`, `loop ran: tagged vm`, or `function ran: tagged vm`), no loop entry ran on the boxed kernel or the evaluator,
  and the evaluator's own
  steps do not grow between the two counts. Evaluator steps are every tally except the `loop ran:` and
  `vm fallback:` records.
- Every program must answer a value, and the VM's answer must equal the evaluator's answer.
- The observed gaps are compared as one map with `knownGaps`. A shape that is not resident and has no entry
  fails. An entry whose shape has closed also fails until the entry is removed. The list only shrinks.

The corpus includes two aliasing shapes, "arrays swapped through a let" and "array shared then written".
Each checks that the VM's answer equals the evaluator's answer, so a write that reaches shared storage fails the property.

## Known gaps

No known gaps are recorded. The corpus has no shape that escapes the register VMs, and `knownGaps` is empty.

Resolved 2026-12-15, refs #1212: the recursion-around-a-loop shape closed when a function that calls itself ran
whole on the tagged VM (`function ran: tagged vm`), so its entry was removed.

## Failures and negative logic

- A program that compiles to nothing, or folds away before it runs, records no loop entry. The VM-run
  requirement makes such a shape fail instead of pass.
- A program that does not compile yields no value and no tallies, so it has no VM run and fails the
  "answers a value" check.
- A gap is never widened to pass. A new escape fails the property, and so does a closed gap whose entry
  remains.

## Dependencies and consumers

Requires [[Eval Vm Coverage Tests]] for `withVm`, [[Eval Program]] for tallied runs, and [[Eval Loop Tier]]
for the tier tally labels. The boxed kernel and tree walker labels come from [[Eval Loop Kernel]] and
[[Eval Loop]].

## Resolved Grill Log

Resolved 2026-12-15, refs #1212.

- **Q:** Why compare evaluator step growth and not fallback reasons alone? **A:** A loop can leave the VM with no
  reason recorded. The boxed kernel and `while let` record a tier but no fallback, so a reason-only check would
  pass them. Step growth catches work that scales with the count and runs outside the VM, whatever the reason.
- **Q:** Why require a VM run? **A:** A program that compiled to nothing, or folded away at compile time, would
  show no escapes and no steps, and would pass. Requiring at least one VM entry shows that the shape reached
  the VM.
- **Q:** Why compare the whole map? **A:** One failure reports every drift at once. Checking one shape at a time
  would hide the others. A closed gap failing until its entry is removed keeps the list honest.

- **Q:** Why add aliasing shapes to a residency corpus? **A:** Residency alone does not catch wrong answers. A `let`
  that shared a register let a later write reach the other name, and only a value comparison with the evaluator
  shows it. The two shapes rotate arrays through a `let` and write a shared array, so both sides must agree.
  **Status:** resolved, refs #1216.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Vm Coverage Tests]] · [[Eval Loop Tier]] · [[VM-COVERAGE]]

## Carried sums (#1351)

- The corpus shapes "array of a declared sum matched in a helper" and "a state stepped through a declared sum" keep a declared sum in the register VM, so each must run as a resident shape with no evaluator steps.
- The corpus shape "bytes read by position" reads `data.at(i % 7)` and `data.at(i % 5)` in a loop and compares an option with `Some(44u8)`. It must run resident with no evaluator steps.

## Constants and callbacks (#1356, #1357)

- The corpus shape "constant read from a called body" reads a declaring-scope integer and text in a helper called from a loop. It must run resident with no evaluator steps.
- The corpus shape "array built to its input length" builds an array as long as its input in a loop. It must run resident with no evaluator steps and no arena rerun beyond the first region.
- The corpus shapes "map over a large array", "filter over a large array", and "reduce over a large array" use function literals on arrays of 16 or more elements. Each must run resident with no evaluator steps.

## Text (#1360)

- The corpus shape "text built and measured each turn" builds text inside a loop and measures it with `length()`. It must run resident with no evaluator steps, and its arena memory must not grow with the turn count.