---
type: module
path: "@root/website/public/assets/download/tabs.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, download]
aliases: [Download Platform Tabs]
---

# Download Platform Tabs

## Purpose and interface

- `tabPlatforms(target)`: turns the install sections of the download page into a tab list. Does nothing when fewer
  than two sections exist. Each section receives `role="tabpanel"` and is labelled by its tab; the tab list is
  prepended to the holder and the holder receives the tabbed class.

## Algorithm

Each tab is a button with `role="tab"`. Selection sets `aria-selected`, moves `tabIndex` so only the selected tab is
in the tab order, and hides the other panels. Arrow keys move the selection with wraparound; Home and End go to
the first and last tab. The initial selection is the panel whose `data-platform` equals `target`, or the first
panel when none matches.

## Negative Logic (Prohibited Paths)

- Non-selected tabs keep `tabIndex = -1`, so the tab order visits one tab per group, as the tab pattern describes.

## Grill Log

- **Q:** Why does the tab list appear only when there are two sections? **A:** A single platform needs no
  switching; the page stays as written.
- **Q:** Why does arrow-key navigation wrap? **A:** Moving past the last platform returns to the first, so no
  key press is a dead end.

## Referenced by

website/public/assets/download/constants · website/public/assets/download/main
