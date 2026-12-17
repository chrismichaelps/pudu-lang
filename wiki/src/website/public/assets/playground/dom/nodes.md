---
type: module
path: "@root/website/public/assets/playground/dom/nodes.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, dom]
aliases: [Playground Page Nodes]
---

# Playground Page Nodes

## Purpose and interface

- `element(tag, className, text)`: a new element, with the class set when given and the text set as text.
- `paragraph(className, text)`: a paragraph element built by `element`.
- `isApplePlatform()`: whether the reader's platform is an Apple one, from the platform data, the platform string, or
  the user agent in that order.
- `focusWithoutScrolling(node)`: focuses a node unless it already has focus, without moving the page.
- `readStored(key)` and `writeStored(key, value)`: read and write browser-local storage. Storage that is unavailable
  yields `null` or is ignored.

## Negative Logic (Prohibited Paths)

- Text is always set as text content; no function here assigns markup.

## Grill Log

- **Q:** Why does `writeStored` swallow the failure? **A:** A browser that keeps nothing still runs the playground; the
  only loss is that a choice such as the pane split is not remembered.
- **Q:** Why does the platform check read the platform data first? **A:** The newer data is the reliable source where
  it exists; the older platform string and then the user agent are fallbacks.

## Referenced by

website/public/assets/playground/dom/markdown · website/public/assets/playground/features/splitter
