---
type: module
path: "@root/examples/social/Db/Schema.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, database]
aliases: [Social Schema]
---

# Social Schema

## Purpose and interface

Schema for the social example, applied at start-up through `Std.Db.Migrate`. Migration 1 creates `post` and
`comment` (with a cascading foreign key from comments to posts) and an index on comment post. Migration 2 creates
`approval`, keyed by post and reader, with an index on post. `apply` runs the migrations and reports a
`SchemaError` with the explanation on failure. Later changes go in new numbered migrations.

## Grill Log

- **Q:** Why is the approval key the pair of post and reader? **A:** The table itself refuses a second approval
  by the same reader, so the rule does not depend on every caller remembering a check.
- **Q:** Why are migrations numbered and never edited? **A:** A migration records itself as applied. Editing a
  shipped migration would leave databases that ran the old text out of step with the file.

## Referenced by

[[Main]] · Db.Approvals · Db.Comments · Db.Posts
