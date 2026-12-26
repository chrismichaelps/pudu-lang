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

The module exports `withVm`, which sets `PUDU_VM` for one action and restores it afterwards. [[Eval Vm Residency Tests]]
reuses it to run each corpus shape with the register VMs on and off.

The module also exports `agrees`. It runs one program with the register VMs on and with `PUDU_VM=off`, and gives
a property that both results are equal. A program that the checker rejects, with a code beginning E1 to E4, fails the
property, because neither side runs it and equal refusals show nothing. [[Test Eval Whole Slot]] and [[Test Eval Nested Values]] use it.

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

[[src/Pudu/Eval/_MOC]] · [[VM-COVERAGE]] · [[Eval Vm Tagged]] · [[src/Pudu/Eval/_MOC]] · [[Test Eval Engine Pause]] · [[Eval Vm Engine]]

## Array pop property (#1212)

The property "stacks built with push and pop match the evaluator" builds arrays with pushes and pops in
the same program, and compares the values with the evaluator. Its pops cross the arena's power-of-two growth
points, and some run on an empty array. An empty pop must leave the array empty, as the evaluator does.

## while let property (#1212)

The property "vm coverage: while let with continue, break and nesting matches the evaluator" runs a `while let`
whose body uses `continue`, `break`, and a nested `while let`, then compares the values with the evaluator. A
`continue` must reach the subject test again, so the property fails if a turn skips that test.

## tuples property (#1212)

The property "vm coverage: tuples and arrays of tuples match the evaluator" builds tuples, pushes them onto an
array, overwrites an element by index, iterates the array, and reads each tuple by position. Each result is
compared with the evaluator under `PUDU_VM=off`.

## strings joined in loops property (#1212)

The property "vm coverage: strings joined in loops match the evaluator" builds strings with `+` and `+=` inside
loops, and compares the values with the evaluator under `PUDU_VM=off`. It includes two names that share a prefix
and then grow apart. Growing one in place must never show in the other, because the shorter name keeps its own
length and copies when it grows.

## self-calling functions property (#1212)

The property "vm coverage: functions that call themselves match the evaluator" runs each program in `recursions`
with the register VMs on and off, and compares the answers. The programs cover:

- answers of each kind: Int (`fib`, `ack`, `deep`), Float (`half`), Bool (`even`), and Str (`word`);
- calls nested in arguments (`ack(m - 1, ack(m, n - 1))`), and both early returns and fall-through tails;
- loops with `continue` inside a self-calling body (`loops`);
- an array read through every frame (`total`);
- recursion within the call depth limit (`fib(20)`, `deep(3000)`) and past it (`deep(9000)`, where the limit is
  4096), so the evaluator reports the depth as it does for every call;
- faults deep inside the recursion: an Int sum that passes the maximum on the way back up (`grow`), and a divide
  by zero five calls down (`split`).

Each answer must match the evaluator's, including the diagnostic and span for the faulting case. A property that
only checks the answer would miss a fault reported at the wrong frame, so the faulting cases compare the
diagnostics as well.

Resolved 2026-12-15, refs #1212: the depth-limit case is in the property because a function region's frames are
bounded by the evaluator's remaining depth. Past that bound the answer must come from the evaluator, not from a
partial run, so the property checks both sides of the bound.

## Carried sums (#1351)

- The property "vm coverage: declared sums match the evaluator" runs a `Shape` sum with a guarded arm, a literal payload arm, an alternative of two bodies, an `if let`, a `known()` method, and a sum stored in an array, and compares each value with the evaluator under `PUDU_VM=off`.

## Bytes and comparisons (#1354)

- The property "vm coverage: bytes read by position match the evaluator" reads a byte with `data.at(i)` over indexes from below zero to past the end. It covers `if let`, equality between two reads, a read against `Some(98u8)`, a read against `None`, and an empty buffer, and compares each result with the evaluator under `PUDU_VM=off`.
- The property "vm coverage: options and sums compare as the evaluator compares them" covers `==` and `!=` on a carried sum, on options of a `Float` (two zeros with different signs, and a not-a-number), and on an option of a `Bool`. The float cases stay in the evaluator, so the property checks the answer the evaluator gives.

## Constants and callbacks (#1356, #1357)

- The property "vm coverage: constants of a called body match the evaluator" calls a helper that reads a `Bool`, an integer, a `Float`, and a text from its declaring scope inside a loop, and compares each result with the evaluator under `PUDU_VM=off`.
- The property "vm coverage: a captured value that changes between entries matches the evaluator" changes the declaring binding between two entries of the same loop, so the second entry must replan. Both entries are compared with the evaluator, including a `Float` that changes only in its bits.
- The property "vm coverage: map, filter, and reduce match the evaluator" runs each method on an array of 16 or more elements with a function literal and a declared function. It compares the results with the evaluator, and it compares faults: a callback that divides by zero on one element reports the same diagnostic, position, and call trace under `PUDU_VM=off`.
- Arrays shorter than 16 elements, a callback with a bound receiver, and a run with a type that implements `Drop` are compared as well, to show that the evaluator answers them.

Resolved 2026-12-25, refs #1356, #1357.

## Text (#1360)

- The property `texts` compares the text of `display` and `show` of integers, unsigned integers, `Bool`s, and texts inside loops, and the counts of `text.length()`, with the evaluator under `PUDU_VM=off`.
## Entries over one array (#1363)

- The property "vm coverage: entries of a loop over one array match the evaluator" enters a loop many times over one array, with writes to that array between the entries. Each entry must read the array as it stands at that entry, so a kept copy of an array the loop writes would fail the property. The values of every entry are compared with the evaluator under `PUDU_VM=off`. See [[Eval Vm Tagged Inputs]].

Resolved 2026-12-25, refs #1363.

## Stricter agreement (nested values)

A program the checker rejects fails `agrees`. Before, both sides refused such a program and the two outcomes were equal, so a
program that never ran passed. Several older programs in this spec never compiled and were repaired: a `set` call became an
index assignment, `+=` became `= ... +`, a record field that is assigned became `mut`, and an `impl` block became a trait impl.

## Shared agreement check (#1421)

The module exports `agrees`, the comparison of the VM's answer with the ordinary evaluator's answer for one program. [[Eval Function Value Tests]] uses it, so both suites apply the same rule for what counts as agreement.
