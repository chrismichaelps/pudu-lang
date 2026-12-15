---
type: module
path: "@root/website/public/assets/playground/lsp/signature.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Signature Help]
---

# Playground Signature Help

## Purpose and interface

- `createSignatureHelp({ editor, session })`: returns `request`, `hide`, `visible`, and `typed`.

Shows the signature of the call being written, above it. The active parameter is marked in the label.

## Algorithm

A call is open when a parenthesis on the caret's line has no closer before the caret, and its opener follows a name. Typing an opening
parenthesis or a comma asks for the signature. The answer applies only while the text is unchanged. The panel is placed above the call
when it fits, otherwise below. The active parameter is identified by its range in the label or by its text.

## Negative Logic (Prohibited Paths)

- No signature is asked for inside a comment or string.
- The panel closes as soon as the caret leaves the open call.

## Grill Log

- **Q:** Why is the panel placed above the call? **A:** The line below is where the reader is typing next; the signature above keeps it clear.
- **Q:** Why is only the caret's line searched for an open call? **A:** `openCallAt` stops at the start of the line, so a call written across
  lines is not recognised and no signature is shown for it.

## Referenced by

website/public/assets/playground/lsp/assist · website/public/assets/playground/text/scan
