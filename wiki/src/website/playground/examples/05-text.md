---
type: module
path: "@root/website/playground/examples/05-text.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Text]
---

# Playground Example Text

## Purpose and interface

Covers text operations: interpolation with `{...}`, escaped braces written `\{` and `\}`, length,
case, splitting, joining, replacement, character iteration, and padding. A constant of
newline-separated score lines is parsed with `Text.wholeOf`, which answers an option, and each line
either becomes a padded row, is reported as not a number, or is skipped when it does not have two
fields.

## Grill Log

- **Q:** How does a malformed score line get reported? **A:** `Text.wholeOf` returns `None` for a
  value that is not a whole number, and the `None` arm prints the offending text instead of
  stopping the run.

## Referenced by

website/playground/examples/04-numbers · website/playground/examples/06-words
