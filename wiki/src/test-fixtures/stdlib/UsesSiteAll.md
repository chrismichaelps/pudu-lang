---
type: module
path: "@root/test-fixtures/stdlib/UsesSiteAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Site All]
---

# Uses Site All

## Purpose and interface

Executable fixture for [[Std Site]] in a temporary directory. Its `main` returns 43 held assertions:
path-to-file mapping with and without a content type (pages named like files included), every unsafe
path refused; a static build with a non-200 page and an escaping path refused, public files copied,
binary bodies written byte for byte; a rebuild writing nothing, then exactly the one changed page; one
worker and eight writing the same files; a Vercel build with its static directory and routes; the
configuration with a fallback, a 404 page, and neither; addresses declared unknown, placed after the pages
and before the fallback, and left out without a 404 page; defaults and host detection; and each
refusal of unusable options.

## Grill Log

- **Q:** Why does the fixture run in a temporary directory? **A:** The site operations write files, so each run uses a fresh directory and leaves nothing behind.
- **Q:** Why are 43 assertions held in one entry? **A:** One count pins every export of the site module, so a missing export changes the total and fails.

## Referenced by

[[Std Site]] · [[Runtime Evaluation Spec]]
