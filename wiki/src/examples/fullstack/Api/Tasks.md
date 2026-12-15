---
type: module
path: "@root/examples/fullstack/Api/Tasks.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Http]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, fullstack, api]
aliases: [Api Tasks]
---

# Api Tasks

## Purpose and interface

JSON edge for the task board. Exports `list`, `one`, `create`, `complete`, `reopen` and `remove`. Each reaches
the same commands and queries as the page edge. Reads are answered `200` with a JSON body, or `404` for a
missing identifier. Commands return `201` on create and `200` on the others. A refused title, a non-numeric
path identifier, or a missing task is `400` or `404`. A database failure is `500`. The title is read from a
JSON body's `title` field, and a body that is not JSON, or has no title, becomes the empty string so the
command layer refuses it with the same message as an empty form field.

## Grill Log

- **Q:** Why does the API hold no validation of its own? **A:** Validation lives in `Service.Commands`, so an
  empty title is refused the same way from a form or from a JSON client.
- **Q:** Why treat a malformed body as an empty title and not a separate error? **A:** A second error
  category at the edge would be a second opinion about validity, which the file's header says must not exist.

## Referenced by

[[Main]] · [[Service Commands]] · [[Service Queries]]
