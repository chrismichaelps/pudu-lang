---
type: module
path: "@root/website/public/assets/playground/config/messages.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, messages]
aliases: [Playground Messages]
---

# Playground Messages

## Purpose and interface

- `MESSAGES`: every sentence the playground shows a reader, in one frozen object. Covers run and format status
  (`running`, `formatted`, `alreadyFormatted`, `changedWhileFormatting`), the empty program and silent result,
  rate limiting, a bad, timed-out, or unreachable answer, paused or unavailable editor help, the run shortcut on Apple
  platforms, the next-problem hint, the reset and example confirmations, share limits, copy results, the output stream
  names, the resize label, and the suggestions label.
- `problems(errors, warnings)`: a summary of the counts, such as `2 errors, 1 warning`, with zero counts omitted.

## Negative Logic (Prohibited Paths)

- No message is built inline in a feature module; a new sentence is added here so wording stays in one place.

## Grill Log

- **Q:** Why do two messages take counts and one takes a key name? **A:** The problem summary and the copy hint
  depend on runtime values; every other message is fixed text.
- **Q:** Why does the timeout message ask the reader to try again rather than report a code? **A:** The reader
  can act on a retry; the code would be meaningful only to the service.

## Referenced by

website/public/assets/playground/config/constants
