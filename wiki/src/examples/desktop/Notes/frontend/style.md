---
type: module
path: "@root/examples/desktop/Notes/frontend/style.css"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Desktop]]"
tags: [module, example, desktop, style]
aliases: [Notes Stylesheet]
---

# Notes Stylesheet

## Purpose and interface

Six rules styling the Notes desktop page. The body uses a light background and a system sans-serif font. A
single centred column holds the form, with a dark green button and a muted status line. The textarea has a
minimum height of 220px and can be resized vertically. The stylesheet has no media queries and no dark theme.

## Grill Log

- **Q:** Why is the body background fixed rather than following the system theme? **A:** The example is
  small and the self-test checks the computed body colour exactly, so one fixed colour keeps that check stable.

## Referenced by

examples/README · index.html
