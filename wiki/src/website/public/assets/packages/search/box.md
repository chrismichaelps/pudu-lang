---
type: module
path: "@root/website/public/assets/packages/search/box.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, search]
aliases: [Package Search Box]
---

# Package Search Box

## Purpose

Turns one package search form into a combobox with a suggestion panel. The form still submits to the full
results page when no suggestion is chosen.

## Interface

- `bindSearchBox(form)`: binds the form's `input[name="q"]`. Does nothing when the input is absent. Reads the
  optional `filter` field as the project filter, and treats a form with the fixed-filter attribute as scoped
  permanently.

## Algorithm

Typing schedules a suggestion request after a short debounce. Each request is made through
website/public/assets/packages/search/client, which cancels the one before it. The answer is rendered by
website/public/assets/packages/search/view and the panel is placed by
website/public/assets/packages/search/place. Arrow keys move a selection wrapping at both ends; Enter opens
the selected row or submits the form when nothing is selected. Escape, a pointer press outside the form, or
focus leaving the form closes the panel. A project row can narrow the search to that project: the project
becomes a removable chip, the hidden `filter` field is set, and Backspace on an empty input clears it.

## Negative Logic (Prohibited Paths)

- A fixed-filter form never shows a removable chip or responds to Backspace by clearing the filter.
- The panel is never placed while hidden; the placement runs only when the panel is shown or the page scrolls.

## Grill Log

- **Q:** Why does the form keep submitting to the results page? **A:** Without script, or when no suggestion
  is chosen, the search still reaches the full results; the combobox only adds to that path.
- **Q:** Why is the scroll listener captured? **A:** Page banners clip overflow, so the panel is fixed and must
  be re-placed when any ancestor scrolls, which a capturing listener observes.

## Referenced by

website/public/assets/packages/search/client · website/public/assets/packages/search/constants
