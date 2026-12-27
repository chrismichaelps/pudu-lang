---
type: module
path: "@root/website/public/assets/packages/source/filter.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, source]
aliases: [Source Tree Filter]
---

# Source Tree Filter

## Purpose and interface

- `bindSourceFilter(root)`: filters the source tree of a package page as the reader types in its `.code-filter`
  input. Does nothing when either the input or the tree navigation is absent.

## Algorithm

The page lists only some files, so focusing the input asks [[Package source tree]] for all of them, and typing
waits for it. If it cannot be read, the filter covers the files already listed.

A file is shown when the query is empty or its recorded path contains the query, compared without case. Folders
are then visited from the deepest upward, so a folder is shown exactly when one of its files is shown. A folder
with a visible match is opened while a query is present.

## Negative Logic (Prohibited Paths)

- A folder is never shown with no visible file beneath it, so an empty query matches nothing that would appear as
  an empty branch.

## Grill Log

- **Q:** Why visit folders in reverse order? **A:** Nested folders appear after their parents in document order;
  visiting deepest first makes each folder's visibility depend only on files already decided.

## Referenced by

website/public/assets/packages/constants
