---
type: module
path: "@root/examples/social/Service/Queries.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, service]
aliases: [Social Queries]
---

# Social Queries

## Purpose and interface

Read side of the social example. It defines the `Feed` record (posts, total, approvals, replies), the `Thread`
record (a post, its replies, and who approved it), and `QueryError`. It exports `feed` and `thread`. `feed` reads
at most 50 posts (the `PAGE` constant) and sums their approval and reply counts. `thread` returns `None` when the
post is absent.

## Grill Log

- **Q:** Why is the feed capped at 50 posts? **A:** A feed with no limit would grow with the table, and the cap
  is stated once so changing it is a single edit.
- **Q:** Why do the totals come from the posts already read? **A:** The totals are the sums of the same rows the
  page shows, so they cannot disagree with them.

## Referenced by

Api.Feed · Web.Feed · Db.Posts · Db.Comments · Db.Approvals
