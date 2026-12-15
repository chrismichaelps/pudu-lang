---
type: module
path: "@root/website/public/assets/playground/features/status.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features]
aliases: [Playground Status]
---

# Playground Status

## Purpose and interface

- `createStatus(node)`: returns `{ setNote, setProblems }` for the toolbar's status element.

The status shows a service note when one is set, and otherwise the problem count with its kind. A note outranks the count.
When there are problems and no note, the element's title suggests the next-problem shortcut.

## Negative Logic (Prohibited Paths)

- A problem count is never shown over a service note; the note is the reason editor help is not answering.

## Grill Log

- **Q:** Why does a service note outrank the problem count? **A:** When editor help is paused, the count may be stale or
  missing; the note tells the reader why, which the count cannot.
- **Q:** Why is the status a single element? **A:** The toolbar has one quiet slot; two competing messages would fight for it.

## Referenced by

website/public/assets/playground/editor/view · website/public/assets/playground/config/messages
