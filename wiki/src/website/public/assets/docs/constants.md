---
type: module
path: "@root/website/public/assets/docs/constants.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, docs, constants]
aliases: [Docs Page Constants]
---

# Docs Page Constants

## Purpose and interface

Names the selectors, the reading-line geometry, and the copy-button labels used by the docs page
scripts: the table-of-contents links, the reading line offset, the end-of-page slack, the code block
copy button, and the copied and failed labels with their display time.

```javascript
export const SECTION_LINKS = ".docs-toc a[href^='#']";
export const READING_LINE_PX = 96;
export const END_SLACK_PX = 2;
export const CURRENT = "location";
export const CODE_COPY = ".code-copy";
export const CODE_FIGURE = ".code-figure";
export const CODE_TEXT = "pre code";
export const COPIED_LABEL = "Copied";
export const COPY_FAILED_LABEL = "Select the text to copy";
export const COPIED_MILLIS = 1800;
```

## Grill Log

- **Q:** Why is the reading line 96 pixels below the top of the window? **A:** A heading reached by
  its own link stops at the top of the page; the offset keeps that heading counted as the one being
  read rather than the previous one.
- **Q:** Why is the copy failure label a request to select the text? **A:** It names the fallback the
  reader can take by hand when the clipboard is refused.

## Referenced by

website/public/assets/docs/contents · website/public/assets/docs/copy
