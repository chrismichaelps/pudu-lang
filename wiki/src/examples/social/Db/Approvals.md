---
type: module
path: "@root/examples/social/Db/Approvals.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, database]
aliases: [Social Approvals]
---

# Social Approvals

## Purpose and interface

Storage for approvals in the social example. Exports `set` and `clear`, `held` (whether a reader has approved a
post) and `readers` (the names that approved a post, sorted). An approval is one row keyed by post and reader.
`set` uses `INSERT OR IGNORE`, so approving twice is a no-op and not an error.

## Grill Log

- **Q:** Why one row per approval and not a counter on the post? **A:** A counter updated by two simultaneous
  requests can lose one increment. A row per approval cannot be lost, and the count is derived.
- **Q:** Why is a second approval not reported as an error? **A:** A repeated click means the reader wants the
  approval, and the state is already reached.

## Referenced by

Db.Posts · [[Service Commands]] · [[Service Queries]]
