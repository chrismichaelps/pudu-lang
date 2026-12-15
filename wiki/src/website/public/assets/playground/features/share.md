---
type: module
path: "@root/website/public/assets/playground/features/share.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features, share]
aliases: [Playground Share]
---

# Playground Share

## Purpose and interface

- `bindShare({ endpoint, limit, editor, copyKeys })`: returns `{ open }`, which opens the share dialog.

The dialog holds a link that carries the program in its query. A link longer than the limit is not offered: the field is
empty, a fixed message explains the limit, and the copy button is disabled. Copying writes the link to the clipboard; when
that is refused, the link is selected and the reader is told the keys for copying it by hand. Closing the dialog returns
focus to the editor.

Where the dialog is not supported, the link is opened in place of the dialog.

## Algorithm

The link is built from the page origin, the share endpoint, and the encoded program. Its length is compared with the limit
before the dialog is shown.

## Negative Logic (Prohibited Paths)

- A link over the limit is never placed in the field or offered for copying.

## Grill Log

- **Q:** Why is the program placed in the link rather than stored on the server? **A:** The link works without any stored
  state; the length limit is the cost of that choice, and the dialog says so when it is reached.
- **Q:** Why does the copy failure select the link instead of showing an error? **A:** The selected link lets the reader copy
  it with the keyboard, which is the fallback the message names.

## Referenced by

website/public/assets/playground/config/messages · website/public/assets/playground/editor/editing
