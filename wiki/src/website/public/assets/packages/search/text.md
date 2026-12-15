---
type: module
path: "@root/website/public/assets/packages/search/text.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, search]
aliases: [Package Search Text]
---

# Package Search Text

## Purpose and interface

- `matchRange(text, query)`: the `[start, end)` range of the first case-insensitive occurrence of the query in
  the text, or `null`. A leading `@` is ignored, and a query containing whitespace is never highlighted.
- `plural(count, one, many)`: the count followed by the singular or plural noun.

## Negative Logic (Prohibited Paths)

- A query with whitespace is not highlighted. The server matches shape queries such as `Str -> Int` word by word,
  so a single range in the text would not show what matched.

## Grill Log

- **Q:** Why ignore a leading `@`? **A:** The owner form of a query is written `@owner`; the owner's handle does
  not contain the sign, so the match must strip it to find the handle.

## Referenced by

website/public/assets/packages/search/view
