---
type: module
path: "@root/website/src/App/Rules.pudu"
fidelity: Active
tags: [website, application, validation]
aliases: [website App Rules]
---
# Website App Rules

`pudu-lang-validator` rules for every message a reader fills in. Search queries and package queries are at most `MAX_QUERY`
(512) characters; package filters at most `MAX_FILTER` (256); module, symbol, document, page, and blog category names at most
`MAX_NAME` (256). A blog post's address is checked as a slug with the same bound. `registrations` attaches each validator to
its kind through `PuduLangMediator.Behaviors.Validation`, so an oversized value is answered `Invalid` before any handler,
ranking, or rendering runs, and [[website Web Answers]] turns it into a no-index 400 page.

The rules bound size only. Every value a reader could send before still answers as it did: an unknown package filter still
lists nothing, a blog category that is not a category has no page, and suggestions still truncate to their own shorter limit.

Resolved Grill Log: bounds are enforced where messages enter the application, once for both routers. _Rejected:_ truncating
silently (a reader would see results for a query they did not send); a bound inside each service (two places to keep in step).

Added in the video lessons work: the `lesson` request kind is validated by the same slug rule as the blog's post kind, so a malformed slug is refused before any lesson is looked up.

## Grill Log

- **Q:** Does a bound silently truncate an oversized query? **A:** No; an oversized value is answered Invalid before any handler runs, so a reader never sees results for a query they did not send.
- **Q:** Where are the bounds enforced? **A:** At message entry, once for both routers, rather than inside each service.

## Referenced by

[[website Site]] · [[website App Messages]]
