---
type: module
path: "@root/website/public/assets/playground/config/constants.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, constants]
aliases: [Playground Constants]
---

# Playground Constants

## Purpose and interface

Holds every tuning value and fixed vocabulary of the playground, each named once. Groups:

- Editor: the island name, indent text and width, the bracket pairs and the closing set they form.
- Timing: the diagnostics, completion, hover, and blur delays, the assist and run timeouts, the number of
  assist failures before a pause, the pause length, and the default retry interval.
- Limits: the default share size limit and the default run time in milliseconds.
- Completion: the trigger sets, the server trigger set, the path text pattern, the page size of the list,
  and the kind names keyed by the protocol's numbers.
- Protocol names: the assist questions, the actions (`run`, `format`), the outcomes, and the HTTP statuses
  that rate-limit or fail a request.
- Split: the storage key and bounds of the editor and output split.
- Diagnostic place: the pattern that reads `Main.pudu:4:7` from a compiler stream.

## Algorithm

Constants that are sets or maps are frozen where they are declared, and the completion kind names are keyed by
the numbers of the wire protocol so the list can present them without a second table.

## Negative Logic (Prohibited Paths)

- Values are not duplicated in other modules; a timing or limit is read from here wherever it applies.

## Grill Log

- **Q:** Why is the space a completion trigger only after `import` and `case`? **A:** The space would otherwise
  open the list in every expression; the comment records the two positions where a name follows it.
- **Q:** Why is the split's fallback 50 with bounds 25 and 80? **A:** Fallback is an even split of the panes; the
  bounds keep either pane from closing completely.
- **Q:** Why are assist failures counted before a pause? **A:** A failing assist endpoint would otherwise be
  retried on every keystroke; three failures pause assist for a fixed interval and the run keeps working.

## Referenced by

website/public/assets/playground/config/messages
