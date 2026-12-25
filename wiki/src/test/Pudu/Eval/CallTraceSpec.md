---
type: module
path: "@root/test/Pudu/Eval/CallTraceSpec.hs"
fidelity: Active
aliases: [Call Trace Properties]
tags: [module, test, runtime, diagnostic]
---
# Call Trace Properties

Checks the call trace that [[Eval Env]] and [[Eval Call]] attach to a run-time failure, as read back through [[Diagnostic Model]] and printed by [[Diagnostic Calls]].

## Properties

Each property compiles a small program with an entry `main`, runs it, and reads the lines
[[Diagnostic Calls]] prints for its single failure.

- **A failure lists the calls it passed through:** a division by zero reached through two nested
  functions lists the innermost function first, each line with the position it reached, and the
  entry `main` last. Nothing is left out.
- **A failure in a method or a literal names it:** a trait method called on a value appears as
  `split`, and a function literal called inside a `map` appears as `<fn>`, followed by `main`.
- **A recursion that never ends lists its two ends:** an unbounded recursion lists 33 lines, the
  24 innermost calls, one line counting the calls left out, and the 8 outermost calls ending at
  `main`. The count left out is above 1000.
- **A failure in the entry lists no calls:** a division by zero written directly in `main` makes
  [[Diagnostic Calls]] answer nothing.

- **A contained failure answers its place:** an action run by `attemptTracedAction` that divides by zero
  inside a function answers its message with the place. The place names the location of the division
  and then the calls, innermost first, ending at the entry `main`, as [[Diagnostic Calls]] `renderPlace`
  writes them. The property compares the lines the program prints.

## Referenced by

[[src/test/_MOC]] · [[Eval Env]] · [[Eval Call]] · [[Diagnostic Calls]]
