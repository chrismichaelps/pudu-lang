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

- Island and editor: `ISLAND_NAME` (`playground`), the indent text and width, the bracket pairs and the closing set they form.
- Timing: the diagnostics, completion, hover, and blur delays; the assist, run, and example timeouts; the run timeout margin;
  the number of assist failures before a pause (`FAILURES_BEFORE_PAUSE`), the pause length, and the default retry interval.
- Limits: the default share size limit and the default run time in milliseconds.
- Completion: the trigger sets (`COMPLETION_TRIGGERS` and the server's `SERVER_TRIGGERS`), the module path pattern, the page
  size of the list, the maximum shown, and the kind names keyed by the protocol's numbers.
- Protocol names: the assist questions (`ASSIST`), the actions (`ACTION`: `run`, `format`, `native`), the outcomes (`OUTCOME`),
  the JSON headers, and the HTTP statuses that rate-limit or fail a request.
- Split: `SPLIT`, with the storage key `pudu-playground-output`, minimum 15, maximum 80, fallback 35, and step 5, all in percent.
- Settings: `SETTINGS_KEY`, `DEFAULT_SETTINGS` (lines off, size 16), `LINES_CLASS`, and `LINE_RATIO` (the line height for each
  pixel of text).
- Feedback: `COPIED_MS`, how long a copy button says it has copied.
- Diagnostic place: `PLACE_PATTERN`, which reads `Main.pudu:4:7` from a compiler stream.

## Algorithm

Constants that are sets or maps are frozen where they are declared, and the completion kind names are keyed by
the numbers of the wire protocol so the list can present them without a second table.

## Negative Logic (Prohibited Paths)

- Values are not duplicated in other modules; a timing or limit is read from here wherever it applies.

## Grill Log

- **Q:** Why is the space a completion trigger only after `import` and `case`? **A:** The space would otherwise
  open the list in every expression; the comment records the two positions where a name follows it.
- **Q:** Why is the split's fallback 35 with bounds 15 and 80? **A:** The output starts smaller than the editor, and the
  bounds keep either pane from closing completely.
- **Q:** Why are assist failures counted before a pause? **A:** A failing assist endpoint would otherwise be
  retried on every keystroke; three failures pause assist for a fixed interval and the run keeps working.

## Referenced by

website/public/assets/playground/config/messages · website/public/assets/playground/features/settings
