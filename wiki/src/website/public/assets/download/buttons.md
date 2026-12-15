---
type: module
path: "@root/website/public/assets/download/buttons.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, download]
aliases: [Download Buttons]
---

# Download Buttons

## Purpose and interface

Makes the download button for the reader's platform the primary one and moves it to the front of the row.

- `preferButton(target)`: if a button in the download row carries `data-platform` equal to `target`, that button
  receives the primary style class and every other button receives the secondary class. The chosen button is
  prepended to the row. Does nothing when `target` is empty or no such button exists.

## Grill Log

- **Q:** Why does the chosen button move to the front rather than only changing its style? **A:** The first
  button in the row is the one a reader reads first; the style alone would leave it in the second position.

## Referenced by

website/public/assets/download/constants · website/public/assets/download/main
