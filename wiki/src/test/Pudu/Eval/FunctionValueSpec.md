---
type: module
path: "@root/test/Pudu/Eval/FunctionValueSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Eval Function Value Tests]
---

# Eval Function Value Tests

## Purpose and interface

Export `functionValueProperties`, registered by [[Pudu Test Cabal Manifest]] and [[Eval Test Coordinator]]. A loop that calls a function value held by a name must call the one the name holds on each run, not the one it held when the loop was first planned. Each program runs the same loop body with two different values, and the result of each run is compared with the ordinary evaluator through `agrees` in [[Eval Vm Coverage Tests]].

Three cases:

- an array writer whose body is `xs.remove(i).insert(i, v)`, next to writers that push or return the array unchanged;
- a constructor passed by name, `Left` or `Right`, called inside a loop;
- a variant captured by a closure and read inside the closure.

## Test contract and dependencies

Each property is a list of programs, run as `(run(a), run(b), run(a))`, so a stale plan shows as a difference in the second or third answer. Requires `agrees` from [[Eval Vm Coverage Tests]] and QuickCheck. No timing threshold and no new dependency.

## Grill Log

- **Q:** Why run the same function value twice, once after another? **A:** A plan reused from the first run gives the wrong second answer, and the third run shows that the plan was not rebuilt after the value changed back.
- **Q:** Why compare against the evaluator instead of fixed values? **A:** The evaluator is the reference semantics, so the test does not restate what each writer answers.

## Referenced by

[[Eval Vm Coverage Tests]] · [[Eval Test Coordinator]] · [[src/test/_MOC]]
