---
type: module
path: "@root/examples/social/View/Style.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Html]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, style]
aliases: [Social Style]
---

# Social Style

## Purpose and interface

Exports `sheet`, which returns the stylesheet for the social example as a string. It defines colour variables for
light and dark schemes, switched with `prefers-color-scheme`, and rules for the header, totals, composer, feed,
post and reply cards, action buttons, and the refused-message box. Braces are written as `\{` and `\}` because a
brace opens an interpolation in a Pudu string.

## Grill Log

- **Q:** Why serve the stylesheet as its own resource? **A:** Pages change on every request and the stylesheet
  does not, so a browser can keep the stylesheet without refetching it with each post.
- **Q:** Why does the page follow the reader's colour scheme? **A:** A fixed scheme would be wrong for readers
  who chose the other one.

## Referenced by

Web.Feed · View.Pages
