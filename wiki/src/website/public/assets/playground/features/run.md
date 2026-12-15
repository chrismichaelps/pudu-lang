---
type: module
path: "@root/website/public/assets/playground/features/run.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features]
aliases: [Playground Runner]
---

# Playground Runner

## Purpose and interface

- `createRunner({ form, endpoint, runMillis, editor, editing, output })`: returns `{ act }`. `act(action)` runs or formats the
  program, where `action` is `run` or `format`.

When no endpoint or no fetch is available, the form is posted and the server answers with the whole page. Otherwise the
program is posted as JSON. A formatting answer replaces the program only when the editor still holds the text that was sent.
Failures are shown as one of the fixed messages: timed out, too many runs, a bad answer, or offline.

## Algorithm

While a request is in flight, the buttons are disabled and the output pane is marked busy; a second action is ignored. The
request timeout is the run limit plus a fixed margin. An answer with no outcome text is refused as a bad answer. A rate-limit
status with no headline is shown as too many runs. A formatting answer is checked against the text it was made from; when
the editor changed in the meantime the result is discarded, and the caret is kept at the same offset when the text is replaced.

## Negative Logic (Prohibited Paths)

- A formatting result is never applied over text the reader has changed since the request.
- The buttons are re-enabled in every case, including failure.

## Grill Log

- **Q:** Why discard a formatted program when the editor changed? **A:** The formatted text was made from an older program;
  applying it would silently remove the reader's newer edit.
- **Q:** Why is there a timeout margin beyond the run limit? **A:** The server enforces the run limit itself; the margin lets its
  answer arrive before the browser gives up.

## Referenced by

website/public/assets/playground/editor/editing · website/public/assets/playground/net/request
