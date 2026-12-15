---
type: module
path: "@root/examples/fullstack/Service/Queries.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, fullstack, service]
aliases: [Service Queries]
---

# Service Queries

## Purpose and interface

Read side of the task-board example. It defines the `Board` record (`tasks`, `total`, `done`, `remaining`) and
exports `board`, which reads all tasks once and derives the counts, and `one`, which returns a single task by
identifier. Both report `Tasks.StoreError` on failure.

## Grill Log

- **Q:** Why does `board` read once and count in memory? **A:** Three separate counts could disagree if a task
  changed between them. One read produces figures that match the list shown beside them.
- **Q:** Why are the counts stored in `Board` and not computed in the view? **A:** The view handles layout only.
  Keeping counting here means the template is not re-counting on each render.

## Referenced by

[[Api Tasks]] · [[Web Tasks]] · [[View Board]]
