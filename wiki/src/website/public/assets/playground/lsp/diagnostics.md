---
type: module
path: "@root/website/public/assets/playground/lsp/diagnostics.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Diagnostics]
---

# Playground Diagnostics

## Purpose and interface

- `createDiagnostics({ session, editor })`: returns `schedule`, `changed`, `reset`, `at`, and `nextAfter`.

Asks for a program's problems after the reader pauses, and keeps the problems already shown in step with the text while the
answer is pending.

## Algorithm

A change first moves each shown problem to its new place (`shiftProblems`), marking them stale, then schedules a fresh question.
The answer is applied only when the text is still the text that was asked. A problem wholly before the change keeps its place;
one wholly after it moves with the text; one touching the changed span is dropped until the server reports again. When a
paused service resumes, a question is sent at once.

## Negative Logic (Prohibited Paths)

- An answer about older text is never shown over the current text.

## Grill Log

- **Q:** Why drop a problem that touches the edit rather than keep it? **A:** Its text is gone or changed; keeping it would underline
  words that no longer say what the problem described.
- **Q:** Why is the delay longer than for completion? **A:** Diagnostics cover the whole program and are not needed at each keystroke.

## Referenced by

website/public/assets/playground/lsp/assist · website/public/assets/playground/model/problems
