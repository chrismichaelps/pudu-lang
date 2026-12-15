---
type: module
path: "@root/examples/desktop/Notes/frontend/index.html"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Desktop]]"
tags: [module, example, desktop, frontend]
aliases: [Notes Index]
---

# Notes Index

## Purpose and interface

Markup page for the Notes desktop example. It holds a title input, a body textarea, a Save button, and an
empty status paragraph. It loads `style.css` and then `main.js`, both relative to the page. The script is at
the end of the body, so the elements exist when the script runs.

## Grill Log

- **Q:** Why is the status line an empty paragraph and not a dialog? **A:** `main.js` writes the save
  result and any error into `#status`, so one fixed element carries both outcomes.

## Referenced by

examples/README · main.js · style.css
