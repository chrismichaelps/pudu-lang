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

- `bindShare({ endpoint, limit, editor, argumentsField, copyKeys })`: returns `{ open }`, which opens the share dialog.

The link is the share endpoint with the program in its `code` query parameter and, when the arguments field is not blank,
the trimmed line in its `arguments` parameter. The dialog offers two formats, chosen by pressed buttons: the bare link, or
Markdown holding the program in a fenced `pudu` block followed by a link labelled with the open-in-playground message.
Copying writes the field to the clipboard; when that is refused, the field is selected and the reader is told the keys for
copying it by hand.

The quick "copy link" button copies the link directly and shows the linked-copied label for `COPIED_MS`. When that copy is
refused, the dialog opens instead, holding the link to copy by hand.

## Algorithm

The link is built from the page origin, the endpoint, and the encoded program and arguments. Its length is compared with
`limit` each time the link is built. The fence in the Markdown form is one backquote longer than the longest run of
backquotes in the program.

## Negative Logic (Prohibited Paths)

- A link over the limit is never placed in the field or offered for copying; the note says the program is too long and the
  copy button is disabled.

## Grill Log

- **Q:** Why is the program placed in the link rather than stored on the server? **A:** The link works without any stored
  state; the length limit is the cost of that choice, and the dialog says so when it is reached.
- **Q:** Why does the copy failure select the link instead of showing an error? **A:** The selected link lets the reader copy
  it with the keyboard, which is the fallback the message names.
- **Q:** Why is the arguments line part of the link? **A:** A program's output can depend on its arguments, so a shared link
  must open the program with the arguments it was run with.

## Referenced by

website/public/assets/playground/config/messages · website/public/assets/playground/editor/editing
