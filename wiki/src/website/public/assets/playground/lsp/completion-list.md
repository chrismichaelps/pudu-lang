---
type: module
path: "@root/website/public/assets/playground/lsp/completion-list.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Completion List]
---

# Playground Completion List

## Purpose and interface

- `createCompletionList({ source, signal, onPick })`: returns the list controller with `open`, `selected`, `count`,
  `itemAt`, `show`, `select`, and `hide`.

The list is a listbox beside the caret. The entry selected is described in a details panel below the list: its detail
line, when it adds to the kind name, and its documentation rendered as Markdown. Each entry shows its label with the
matched characters marked and its kind name.

## Algorithm

Entries take the mouse press without moving focus from the editor; the press picks the entry. The text area is wired
with the combobox role and points at the active entry. Selection scrolls the entry into view when asked and updates the
details panel.

## Negative Logic (Prohibited Paths)

- The labels and detail text are set as text; only documentation passes through the Markdown module.

## Grill Log

- **Q:** Why cancel the mouse press default on entries? **A:** Moving focus would blur the editor and close the list before the
  pick registers.
- **Q:** Why does the details panel hide when there is nothing to show? **A:** An empty panel would take space beside the list
  for no content.

## Referenced by

website/public/assets/playground/lsp/completion · website/public/assets/playground/dom/markdown
