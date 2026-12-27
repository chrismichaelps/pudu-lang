---
type: module
path: "@root/website/public/assets/packages/source/tree.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, source]
aliases: [Package source tree]
---

# Package source tree

## Purpose and interface

- `wholeTree(nav)`: replaces the sidebar's short list with every file of the release, read from the address in
  `data-tree`. Asked for once a page; a failed request may be asked again.
- `bindSourceTree(root)`: opens a closed directory in place. When the tree cannot be read, its link is followed.

## Algorithm

The answer is parsed as a document and its `.code-tree` adopted. Directories that were open stay open, and the
current file keeps its mark. A modified click is left to the browser.

## Negative Logic (Prohibited Paths)

- The tree is not asked for when the page loads: only a reader who opens a directory or uses the filter needs it,
  and a crawler does neither.

## Grill Log

- **Q:** Why not ask on hover? **A:** Moving across the list would ask for it on most visits, which is the cost
  this removes.

## Referenced by

[[Source Tree Filter]] · [[website View Packages Source]] · [[Package install controls]]
