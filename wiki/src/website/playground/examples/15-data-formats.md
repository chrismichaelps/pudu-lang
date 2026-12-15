---
type: module
path: "@root/website/playground/examples/15-data-formats.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Data Formats]
---

# Playground Example Data Formats

## Purpose and interface

Reads a JSON document into a `User` record and writes records back as pretty-printed JSON. The
`userFrom` function chains `?` over `Json.field` and `Json.asText`/`Json.asInt`, so a missing or
wrongly typed field makes it answer `None`. A CSV constant is parsed with `Csv.parseTable`, then
totalled by a `team` column into a `Map`, and its `name` column is read with `Csv.column`.

## Grill Log

- **Q:** Why does `userFrom` return an option rather than a result? **A:** An entry lacking a field
  is skipped and counted in the output; the caller only needs to know whether a user was built.
- **Q:** How is a quoted CSV field handled? **A:** The sample row `"lin, jr"` contains a comma, and the
  parser reads it as one field, so the team totals still count that row under `red`.

## Referenced by

website/playground/examples/14-testing · website/playground/examples/16-html
