---
type: module
path: "@root/website/public/assets/packages/clipboard/copy.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, clipboard]
aliases: [Package Copy Buttons]
---

# Package Copy Buttons

## Purpose and interface

- `bindCopyButtons(root)`: binds every element under `root` carrying `data-copy`. A click writes the attribute's
  value to the clipboard, shows the copied label, and restores the original text after the display interval.
  A refused write shows the select-the-text label instead.

## Negative Logic (Prohibited Paths)

- No fallback selection here. Unlike the docs page copy, a package button holds only its value in an attribute
  and offers no selection to fall back to.

## Grill Log

- **Q:** Why is the value stored in a data attribute here when the docs page reads it from the block? **A:** A
  package install line has no code block to read from; its command is the attribute, and
  website/public/assets/packages/install/picker rewrites that attribute when the version changes.

## Referenced by

website/public/assets/packages/constants · website/public/assets/packages/install/picker
