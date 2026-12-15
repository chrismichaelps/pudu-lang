---
type: module
path: "@root/website/public/assets/playground/model/problems.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, model]
aliases: [Playground Problems]
---

# Playground Problems

## Purpose and interface

- `validProblems(list)`: the entries that have a message and four integer range positions.
- `shiftProblems(problems, before, after)`: the problems after an edit.
- `problemsAt(problems, text, offset)`: the problems whose range holds an offset.
- `nextProblemOffset(problems, text, caret)`: where the next problem after the caret starts, wrapping round, or -1.
- `countProblems(problems)` and `isError(problem)`: the error and warning counts, and whether one problem is an error.

## Algorithm

Offsets are computed from positions in the text, and a problem's end is at least one character past its start. An edit moves problems
through the changed span found by `changedSpan`.

## Negative Logic (Prohibited Paths)

- A malformed entry from the server is dropped before it reaches the view.

## Grill Log

- **Q:** Why is a zero-width problem given one character? **A:** An empty range would draw no mark, and the reader would see nothing where
  the server reported a problem.
- **Q:** Why does the severity constant decide error counts? **A:** Every other kind is counted as a warning, so the count of problems
  always equals errors plus warnings.

## Referenced by

website/public/assets/playground/lsp/diagnostics · website/public/assets/playground/text/scan
