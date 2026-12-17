---
type: module
path: "@root/website/scripts/packages/discover.test.mjs"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, scripts, packages, test]
aliases: [Package Discovery Tests]
---

# Package Discovery Tests

## Purpose and interface

Tests for package discovery against a fake repository search. Run with
`node --test website/scripts/packages/discover.test.mjs`.

Assertions:

- Discovery lists every matching repository past the search cap, skips archived ones, and orders by stars.
- A small topic is read in a single search slice.
- A single day holding more repositories than the cap is reported through the warning callback rather than
  being silently cut.

The fake search filters by a `created:A..B` date range, pages results at the requested size, and never
returns more than the search cap in total, as the forge does.

## Grill Log

- **Q:** Why does the fake search enforce the cap? **A:** Discovery must split the date range to read past
  the forge's search limit. A search that does not cap would let a broken split pass unnoticed.
- **Q:** Why a warning rather than an error for an overfull day? **A:** The day cannot be split further,
  so the result is incomplete. The test requires the gap to be reported, not hidden.

## Referenced by

website/_MOC
