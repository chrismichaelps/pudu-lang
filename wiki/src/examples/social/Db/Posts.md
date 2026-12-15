---
type: module
path: "@root/examples/social/Db/Posts.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, database]
aliases: [Social Posts]
---

# Social Posts

## Purpose and interface

Storage for posts in the social example. It defines the `Post` record (identifier, author, body, time, approval
count, reply count, and whether the requesting reader approved it) and exports `feed` (newest first, limited),
`find`, `add`, and `remove`. Every read uses one shared statement that computes both counts and the reader's own
approval in subqueries. `remove` deletes approvals, replies and the post in one transaction.

## Grill Log

- **Q:** Why are counts computed in one statement? **A:** A feed with a separate query per post would run one
  query per row, and each would read at a different moment.
- **Q:** Why does `remove` delete children explicitly when the schema has cascading foreign keys? **A:** SQLite
  leaves foreign keys off by default, so the program deletes the children itself, inside one transaction.

## Referenced by

Db.Approvals · Db.Comments · [[Service Commands]] · [[Service Queries]]
