---
type: module
path: "@root/website/public/assets/packages/constants.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, constants]
aliases: [Package Page Constants]
---

# Package Page Constants

## Purpose and interface

Shared values for the package pages: the copy button labels, the display time of the copied state, and the
class that hides a code-tree entry.

```javascript
export const COPIED_LABEL = "Copied";
export const COPY_FAILED_LABEL = "Select the text to copy";
export const COPIED_MILLIS = 1800;
export const HIDDEN_CLASS = "code-tree-hidden";
```

## Grill Log

- **Q:** Why does the copied label match the docs page wording? **A:** Both pages offer the same copy action,
  so a reader sees the same confirmation in either place.

## Referenced by

website/public/assets/packages/clipboard/copy · website/public/assets/packages/source/filter
