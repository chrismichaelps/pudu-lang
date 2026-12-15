---
type: module
path: "@root/website/public/assets/playground/lsp/assist.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Assist]
---

# Playground Assist

## Purpose and interface

- `startAssist(editor, { endpoint, enabled })`: assembles the editor's language assistance and returns `available`,
  `nextProblem`, `hideAll`, `changed(before, after, typed)`, `replaced()`, and `key(event)`.

Assembles diagnostics, completion, hover, and signature help over one shared session. The module decides nothing about
meaning; it decides when to ask and how to present an answer.

## Algorithm

Mouse movement goes to the hover module; scrolling, a mouse press, or a blur hides the open panels, the blur after a short
grace interval. `changed` first updates diagnostics and hides hover, then after the edit completes (a microtask) hands the
typed character to completion and signature help, so they read the caret the edit placed. `key` gives the open completion
list the first chance at a key, then handles Control with Space (request completion), F8 (next problem), and Escape (close
signature or hover). Keys other than modifiers hide hover, and caret keys close completion.

## Negative Logic (Prohibited Paths)

- Completion and signature help never read the caret before an edit has finished placing it.
- Hover is not shown while completion is open.

## Grill Log

- **Q:** Why defer completion until after the change? **A:** Typing an opening bracket inserts its closer and moves the caret;
  reading the caret during the edit would see the position before it moved.
- **Q:** Why a grace interval on blur? **A:** Focus moving to a panel inside the editor would otherwise close the panel before
  the reader could use it.

## Referenced by

website/public/assets/playground/lsp/session · website/public/assets/playground/editor/keys
