---
type: module
path: "@root/examples/social/Api/Feed.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Http]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, api]
aliases: [Social Api Feed]
---

# Social Api Feed

## Purpose and interface

JSON edge for the social example. Exports `feed`, `thread`, `publish`, `reply`, `approve`, `withdraw` and
`retract`. Reads answer `200` with JSON. Writes answer `201` when they create (publish, reply) and `200` otherwise.
A refused write is `400`, an absent post is `404`, and a storage failure is `500`. The reader's name comes
from the `reader` query field for reads and from the `reader` field in the JSON body for approvals. A
malformed body yields empty fields, which the command layer refuses.

## Grill Log

- **Q:** Why is the post length limit not repeated here? **A:** The limits are in `Service.Commands`. The
  edge forwards the text and reports whatever refusal comes back, so the JSON and page edges match.
- **Q:** Why do approvals read the name from the body and reads read it from the query? **A:** Reads are
  GET requests, which carry no body. Writes already have a JSON body.

## Referenced by

[[Main]] · [[Service Commands]] · [[Service Queries]]
