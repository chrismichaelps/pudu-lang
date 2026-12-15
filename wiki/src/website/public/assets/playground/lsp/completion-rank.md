---
type: module
path: "@root/website/public/assets/playground/lsp/completion-rank.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Completion Ranking]
---

# Playground Completion Ranking

## Purpose and interface

- `usableItems(result)`: the items of an answer that have a non-empty label, ordered by their sort text when the answer gives
  one.
- `rankCompletions(items, typed)`: the items that match the text typed since the request, with the label ranges to mark.
- `onlyRepeats(ranked, typed)`: whether the only remaining entry is the name already typed.

## Algorithm

Matching is made against the filter text when an item has one, otherwise the label. Three groups are formed in order: names
that start with the typed text as written, names that start with it in another case, and names containing its letters in
order. Each group keeps the server's order. The result is cut to the shown maximum. Marks are drawn only when the matched text
is the label itself.

## Negative Logic (Prohibited Paths)

- The server's order is never re-sorted within a group; the nearest names the server ranked first stay first.

## Grill Log

- **Q:** Why separate case-insensitive matches from in-order letter matches? **A:** Typing `gre` should bring `greet` before
  `GREETING`, and a name that only holds the letters scattered through it should come after both.
- **Q:** Why is a single entry equal to the typed name hidden? **A:** The list would offer only what the reader has already typed,
  which tells them nothing new.

## Referenced by

website/public/assets/playground/lsp/completion · website/public/assets/playground/text/scan
