---
type: module
path: "@root/website/public/assets/download/main.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, download]
aliases: [Download Page Entry]
---

# Download Page Entry

## Purpose and interface

Entry script of the download page. It reads the reader's target, prefers that platform's button, and tabs
the install sections so the reader's platform is selected first. It exports nothing.

## Algorithm

One target is read once and passed to both `preferButton` and `tabPlatforms`, so the button and the tab
selection agree.

## Grill Log

- **Q:** Why is the target computed once? **A:** The button row and the platform tabs must choose the same
  platform; reading the target twice could let them diverge.

## Referenced by

website/public/assets/download/buttons · website/public/assets/download/tabs
