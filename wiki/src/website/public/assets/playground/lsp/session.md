---
type: module
path: "@root/website/public/assets/playground/lsp/session.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Assist Session]
---

# Playground Assist Session

## Purpose and interface

- `createSession({ endpoint, enabled, onNote, signal })`: returns `available`, `ask(method, text, position, trigger)`, and
  `onResume(listener)`.

Sends questions to the playground's assist endpoint. Each question carries the whole program, so an answer is about exactly the
text it was asked for.

## Algorithm

A newer question of the same method withdraws the older one still pending. A rate-limit answer pauses questions for the interval
the server gives, or a default. An answer that is not an answered outcome counts as a failure when the status is a server error.
Failures are counted; after a fixed number, questions pause for a fixed interval and the reader is told once through `onNote`. A
successful answer clears the note. When a pause ends, the resume listeners run, so diagnostics are asked again.

## Negative Logic (Prohibited Paths)

- No question is sent while paused, while the editor is ended, or when assistance is unavailable in the browser.
- A cancelled question is not counted as a failure.

## Grill Log

- **Q:** Why does each question carry the whole program? **A:** The answer must match the exact text it was asked for, which is how stale
  answers are recognised and dropped by the callers.
- **Q:** Why pause after several failures rather than retry? **A:** A failing service asked on every keystroke adds load without helping; the
  editor keeps running without help and resumes asking once the pause ends.

## Referenced by

website/public/assets/playground/lsp/assist · website/public/assets/playground/net/request
