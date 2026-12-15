---
type: module
path: "@root/website/public/assets/packages/search/view.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, search]
aliases: [Package Search View]
---

# Package Search View

## Purpose and interface

- `suggestionList(answer, query, listId)`: builds the listbox for one suggestion answer and returns it with its
  selectable rows in order.
- `summary(answer)`: the status sentence announced after an answer, or the empty message.

The list has four sections in order: owners, projects, declarations in the filter or package declarations, and the
standard library. A project row carries its name as a filter. A footer row links to the full results page when the
page holds more matches than are shown, and a second footer row links to the standard library results.

## Algorithm

Every node is created with `createElement` and `textContent`, so names from the answer are never parsed as markup.
The first occurrence of the query in a name is wrapped in a mark element. Rows are anchors with the option role and
are kept in a flat array so keyboard selection moves through them in display order.

## Negative Logic (Prohibited Paths)

- No answer text is assigned as HTML. Every value from the endpoint enters through `textContent` or a property.
- A broken owner image removes itself instead of showing a broken icon; the fallback mark remains.

## Grill Log

- **Q:** Why are the footer links separate rows? **A:** They are selectable with the keyboard like any suggestion,
  so reaching the full results needs no pointer.
- **Q:** Why is the "more" footer shown only when the query is non-empty? **A:** An empty query has no results page
  to link to, and the footer would otherwise name a search the reader did not make.

## Referenced by

website/public/assets/packages/search/box · website/public/assets/packages/search/text
