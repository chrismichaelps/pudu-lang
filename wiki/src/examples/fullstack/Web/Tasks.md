---
type: module
path: "@root/examples/fullstack/Web/Tasks.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Http]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, fullstack, web]
aliases: [Web Tasks]
---

# Web Tasks

## Purpose and interface

Page edge of the task-board example. Exports `board` (renders the page, `500` on a read failure), `stylesheet`,
`add`, `toggle`, `remove` and `missing` (a `404` text response). Every write answers with `303` to `/`. `toggle`
reads the task first and then completes or reopens it, so the button flips the current state. A path identifier
that is not a number gets `400`. `numberOf` refuses any non-digit text and does not coerce it.

## Grill Log

- **Q:** Why answer writes with a redirect? **A:** A browser refresh after a POST would otherwise repeat the write.
  A `303` to the board means a reload only repeats the read.
- **Q:** Why does `toggle` read before writing? **A:** The button means "the other state", and the page may be
  stale. Reading first decides the command from the current row.

## Referenced by

[[Main]] · [[View Board]] · [[Service Commands]]
