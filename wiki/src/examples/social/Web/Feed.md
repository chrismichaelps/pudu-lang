---
type: module
path: "@root/examples/social/Web/Feed.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Http]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, web]
aliases: [Social Web Feed]
---

# Social Web Feed

## Purpose and interface

Page edge of the social example. Exports `feed`, `thread`, `stylesheet`, `publish`, `reply`, `approve`,
`withdraw`, `retract`, `retractReply` and `missing`. Every write answers `303` to a page with the reader's name in
the query. When a write is refused, the refusal text goes in a `refused` query field so the next page can show it.
`feed` and `thread` read the reader from the `reader` query field. Non-numeric identifiers and absent posts get a
`404` page.

## Grill Log

- **Q:** Why carry a refusal in the address? **A:** The next request is a fresh GET with no session, so the
  message must travel with the redirect or a refused action would fail silently.
- **Q:** Why do writes redirect instead of rendering? **A:** A reload after a POST repeats the write unless the
  response is a redirect.

## Referenced by

[[Main]] · View.Pages · [[Service Commands]]
