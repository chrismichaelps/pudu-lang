---
type: module
path: "@root/examples/social/Db/Comments.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, database]
aliases: [Social Comments]
---

# Social Comments

## Purpose and interface

Storage for replies in the social example. It defines the `Comment` record and exports `under` (replies to a
post, oldest first), `add` (writes a reply and reads it back) and `remove` (deletes a reply by identifier, and
reports whether one existed). Reads go through a private `read` that maps each row, and identifiers cross the
driver boundary as 64-bit integers.

## Grill Log

- **Q:** Why are replies oldest first while the feed is newest first? **A:** A conversation is read in the order
  it happened. A feed lists what is new. The two orders answer different questions.
- **Q:** Why does `add` read back the newest row? **A:** `add` reads with `ORDER BY id DESC LIMIT 1` after the insert, so the row returned is the reply just written only when no other reply is inserted in between. The file does not guard against that case.

## Referenced by

[[Service Commands]] · [[Service Queries]] · Db.Posts
