---
type: module
path: "@root/website/public/assets/docs/copy.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, docs, clipboard]
aliases: [Docs Code Copy]
---

# Docs Code Copy

## Purpose

Binds the copy button of each code block on the docs page. The button copies the text of the block it
belongs to.

## Interface

- `bindCodeCopy(root = document)`: binds every `.code-copy` button under `root` whose `.code-figure`
  holds a `pre code` element. Runs once at load for the whole document.

## Algorithm

The button's text is read from the code element when clicked, so no second copy of the code is kept in
an attribute. The asynchronous clipboard is tried first. When it is missing or refuses, a hidden read-only
text area is filled, selected, and copied with the command the browser provides for that purpose. The button
label shows the result and returns to its original text after the display interval.

## Negative Logic (Prohibited Paths)

- Buttons are revealed only when bound: `button.hidden` is cleared here, so a page read without script shows
  no button that does nothing.
- The code text is never duplicated into an attribute.

## Grill Log

- **Q:** Why does the text come from the block and not from a data attribute? **A:** A data attribute would
  double the size of every code block on the page.
- **Q:** Why keep the selection fallback? **A:** The asynchronous clipboard is unavailable on insecure pages and
  in frames without permission; the fallback copies in those cases.

## Referenced by

website/public/assets/docs/constants
