---
type: module
path: "@root/website/playground/examples/16-html.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example HTML]
---

# Playground Example HTML

## Purpose and interface

Builds HTML as typed values with `Std.Html.Build`. `row` and `page` compose `tr`, `td`, `table`,
`section`, and `h1` nodes with `says` for text and `holding` for children. Text is escaped by
construction: a note containing a script element is written as text. `H.a().hrefChecked` refuses a
`javascript:` target and answers an error, while a plain `href` is kept.

## Grill Log

- **Q:** Why does the example render the script note rather than strip it? **A:** The text is
  escaped at construction, so the note appears as literal characters on the page and no markup is
  produced from it.
- **Q:** Why does a link get a checked variant? **A:** A link target can run code, so
  `hrefChecked` returns an error for a refused scheme, and the caller decides what to show.

## Referenced by

website/playground/examples/15-data-formats · website/playground/examples/17-http
