---
type: module
path: "@root/website/public/assets/packages/search/constants.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, search, constants]
aliases: [Package Search Constants]
---

# Package Search Constants

## Purpose and interface

Names the suggestion endpoint, the debounce interval, the panel widths, the selectors and classes of the search
box, and the messages shown in the panel.

- Timing and size: `SUGGEST_PATH = "/packages/suggest"`, `DEBOUNCE_MILLIS = 120`, `SCOPED_WIDTH = 560`,
  `HELP_WIDTH = 320`.
- Selectors and classes: the form selector, the fixed-filter attribute, the panel, list, status, chip and
  selected-row classes, and the server-rendered active filter selector.
- `MESSAGES`: the loading, empty, failed, project-hint, open-hint, and standard-library labels. The empty message
  names the forms a query can take.

## Grill Log

- **Q:** Why is the debounce 120 milliseconds? **A:** Short enough that suggestions appear as the reader pauses,
  long enough that a word typed quickly sends one request rather than one per letter.
- **Q:** Why does the failed message point to Enter? **A:** When suggestions are unavailable the form still
  submits, so Enter is the way to reach full results.

## Referenced by

website/public/assets/packages/search/box · website/public/assets/packages/search/client
