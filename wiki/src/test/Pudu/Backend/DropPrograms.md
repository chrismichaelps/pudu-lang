---
type: module
path: "@root/test/Pudu/Backend/DropPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, backend, ownership]
aliases: [Backend Drop Programs]
---

# Backend Drop Programs

## Purpose

Hold the two-engine drop corpus: programs whose drop traces the interpreter
and native code must print identically, and programs that stop with values
still owned.

## Interface

`dropSuccessPrograms :: [(String, Text, Text)]` and
`dropStopPrograms :: [(String, Text)]`.

## Algorithm

Every success program declares `Res` with a `Drop` implementation that prints
its name, and a `main` that exercises the ways ownership ends:

- a block that owns an inner value;
- a function that returns early;
- a `?` that leaves a function with an `Err`;
- `break` and `continue` inside a loop;
- a match that binds a payload;
- an assignment that replaces an owned value;
- a statement temporary and `let _ = value`;
- a moved local and a value passed back from a call;
- a value moved on one branch only, which the other branch still owns;
- a user `drop` on a record whose fields also need drop;
- a closure whose parameter owns a value, dropped when the closure ends;
- an async function and an async lambda whose parameters own values. Each is
  awaited where it is made, so the task runs once, drops its parameters when
  the body ends, and drops them whether or not the body names them. An owning
  task not awaited where it is made is E4010, so the corpus does not store one.
- an awaited result that needs drop. The task's result becomes the awaiting
  scope's value, and that scope drops it when it ends.
- variants without a payload, bare (`Empty`) and qualified (`Mode.On`), built
  as values of sums that need drop. The program prints `built`, then `drop
  mode` twice, then `drop full`.
- an early exit (`?` or `break`) in a later operand of a record, tuple, sum, or
  call after an earlier owned operand was evaluated. Each earlier owned operand
  must drop in LIFO order before the early exit leaves.
- a value lent with `&mut` to functions and methods, returned early or late,
  dropped once when its owner ends (#1438).

The expected trace is written by hand. It fixes the order: newest declaration
first within a scope, user `drop` before parts, parts in declaration order,
and replacement before the store.

The stop program panics in a callee while the caller still owns values; both
engines must print the values' drops before the panic report. It joins the
existing differential conformance property without a handwritten trace, so
the interpreter is the oracle.

## Negative Logic

No expected trace is copied from a native run. A trace that disagrees with
the interpreter fails the property rather than becoming the new expectation.

## Edge Cases

The success corpus is also counted for allocations: every allocation the drop
corpus makes must be released, so a drop that runs but leaks still fails.
Values that need no drop are not in the corpus; they keep the reading
semantics every program had.

The expanded corpus also stops during tuple, record and sum construction,
after a resource operand has run, and during a later argument passed through a
stored callable. These cases pin the point at which temporary owners become
the caller's cleanup responsibility. A depth-limit refusal while moving a
resource through recursion checks that the last caller still owns it when the
callee is refused. A 40-argument direct call and a 40-argument call through a
stored function value cover transfer positions beyond the old fixed mask and
the closure-call argument offset; the handwritten trace also checks that all
40 parameters drop once in reverse order.

## Grill Log

- **Q:** Why a handwritten trace for success programs? **A:** A differential
  test alone would accept two engines that agree on the wrong order.
  _Rationale:_ the trace pins the order the specification promises, and the
  interpreter comparison pins the rest.
- **Q:** Why no handwritten trace for the stop program? **A:** A panic's
  report includes a call site and the process status; the interpreter is the
  only oracle for that text. _Rationale:_ the drop order before the report is
  what the corpus is testing.
- **Q:** Why put the corpus in the counted-allocation harness too? **A:** A
  drop call that releases nothing would still match the trace. _Rationale:_
  the leak check is the other half of ownership.

## Referenced by

[[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[Type Check Ownership Spec]] · [[Native Emission Coverage]]
## Partial construction and call operands (#1028)

Success and stop programs cover a droppable tuple member, record field, sum payload, direct argument and stored-callable argument followed by a stopping expression. Expected traces require every earlier value to drop once before the stop is reported. The same fixtures run in both evaluators and native emission, and successful cleanup remains counted for allocations.

Resolved Grill Log: expected traces are written independently. Each case puts the stop after an observable earlier resource so dropping too early, too late, twice or not at all changes the trace.
