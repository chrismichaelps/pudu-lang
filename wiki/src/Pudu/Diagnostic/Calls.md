---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Diagnostic/Calls.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, diagnostic, runtime]
aliases: [Diagnostic Calls]
---

# Diagnostic Calls

## Purpose

Print the calls a run-time failure passed through. A failure names the position it reached, and a
failure inside a helper function is easier to read when the chain of calls above it is listed too.
The module turns the call trace carried by a [[Diagnostic Model]] value into text, one line per call,
innermost first, ending with the program's entry.

## Interface

### Signatures

```haskell
renderCalls :: Map SourceName Source -> Diagnostic -> Maybe Text
renderPlace :: Map SourceName Source -> Diagnostic -> Text
```

The trace itself is recorded by [[Diagnostic Model]] (`Call`, `withCall`, `diagnosticCalls`) and filled
by [[Eval Env]] (`passing`, `within`) and by the loop and register machine pages that lower a body into its caller.

`renderPlace` gives the place a contained failure reports: an indented line naming where the failure
happened, followed by the lines of `renderCalls` when there are any. A location outside the supplied
sources is named by its file alone, without a position. [[Eval Env]] holds the function as `envPlace`,
and the runner supplies it, so the evaluator never imports this module.

### Governance

- Rendering is a pure function of the diagnostic and the snapshots it points into. It takes no style
  and writes no escape sequences; the text is plain.
- A failure with fewer than two recorded calls yields `Nothing`. Its position already says what the
  trace would say, so nothing is printed.
- Each line names a function and the position the run reached inside it. Argument values are never
  printed. A failure's text goes to logs, and an argument may hold a secret.
- When calls were left out, the output says how many, between the innermost and the outermost lines.
- The module is separate from [[Diagnostic Render]] on purpose. The native engine bakes the renderer's
  text into its generated code and must keep matching it. The call trace is a new surface with no
  native counterpart yet, so it lives apart and can change without touching the baked text. It does
  not import the renderer.

### Linkage

- **Requires:** [[Diagnostic Model]], [[Source]].
- **Consumed by:** the `pudu` executable for `run`, `test` and `explain`, see [[Pudu CLI]].

## Algorithm

Read the trace as the model returns it: innermost calls, the count left out, outermost calls. If the
two kept lists hold fewer than two calls in total, return nothing. Otherwise pair each call with a
position. The first innermost call is paired with the span of the diagnostic itself, since that is
where the run stopped. Every later call is paired with the call site of the call before it, because
that site is where the earlier call was made from, which is the position reached in this function.

When calls were left out, a line `... N more calls` (with no position) stands between the two kept
groups. The first outer call after that line is known by name only, because the position it reached
belongs to one of the omitted calls. Its successors are paired as before. The last line is the
outermost call the trace kept. A call whose position belongs to no supplied snapshot is printed by
name without a location.

## Negative Logic (Prohibited Paths)

- No argument values, no environment reads, no terminal detection, no IO.
- No invented locations for a call whose snapshot is missing.
- No rendering for a failure with fewer than two calls.

## Edge Cases

- A runaway recursion produces the innermost and outermost windows and one line stating how many calls
  were left out, so the output stays the same size however deep the stack went.
- A failure raised outside any function call has an empty trace and prints nothing.
- A call whose site is unknown is still listed by name.

## Depth

DEPTH 0.4 (SHALLOW). It is one total function over a read-only trace. Its value is keeping the
layout of call lines in one place for the command line to print.

## Grill Log

Resolved 2026-12-24, refs #1336.

- **Q:** Why build the trace while the failure unwinds, instead of recording every call on the way
  down? **A:** While unwinding. _Rationale:_ a run that never fails pays nothing: a call adds its entry
  only when its action aborts, and the success path is untouched. _Rejected:_ a call stack kept on every
  call, which costs time and memory on runs that never print it.
- **Q:** Why keep only a bounded number of calls? **A:** Twenty-four innermost and eight outermost,
  with a count of the rest. _Rationale:_ a runaway recursion would otherwise build a trace as long as the
  stack and make the failure report grow with the program's behaviour. A bounded trace keeps the
  report in constant space and still shows where the failure started and how the run was entered.
  _Rejected:_ an unbounded list; printing only the innermost calls, which hides the entry.
- **Q:** Why leave argument values out? **A:** Because a failure's text goes to logs, and an argument
  may be a secret or a large value. _Rationale:_ the name and the position already identify the call;
  the values would add risk without making the location clearer. _Rejected:_ printing argument values
  for debugging, which would need its own opt-in and is out of this slice.
- **Q:** Why a separate module rather than extending [[Diagnostic Render]]? **A:** The native engine
  bakes the renderer's text into its output, and that text must keep matching the interpreter. A new
  section inside the renderer would change text the native side depends on. _Rationale:_ a separate
  module lets the call trace grow without touching the baked text. _Rejected:_ adding the trace lines
  to the existing renderer.
- **Q:** Should a failure with a single call print a one-line trace? **A:** No. _Rationale:_ the
  position already names the one call that was made. _Rejected:_ a trace with one line that repeats
  the headline.

## Referenced by

[[src/Pudu/_MOC]] · [[Diagnostic Model]] · [[Diagnostic Render]] · [[Eval Env]] · [[Pudu CLI]]
