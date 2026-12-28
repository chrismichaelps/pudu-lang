---
type: module
path: "@root/website/public/assets/playground/features/settings.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features, settings]
aliases: [Playground Settings]
---

# Playground Settings

## Purpose and interface

- `bindSettings({ form, onResize })`: binds the editor settings dialog (`#playground-settings-dialog`) and its opener
  (`#playground-settings`). The settings are whether lines are numbered and the editor's text size.

Changing the line checkbox or the size select stores the choice and applies it. The dialog's default button stores
`DEFAULT_SETTINGS` and applies it. Applying toggles `LINES_CLASS` on the form, sets `--editor-size` to the size in pixels and
`--editor-line` to that size times `LINE_RATIO`, and calls `onResize`. The opener opens the dialog with `showModal`.

## Algorithm

Settings are kept under `SETTINGS_KEY` as JSON. On bind, the stored value is read with a default for each field that is
missing or of the wrong type: a boolean for lines and an integer for size. A value that does not parse falls back to the
whole default.

## Negative Logic (Prohibited Paths)

- A stored value is never applied as read: each field is checked for its type first.

## Grill Log

- **Q:** Why are the settings kept in the browser? **A:** They are a reader's preference for this screen, not a property of
  the program, so the server holds nothing about them.
- **Q:** Why check each field's type rather than the whole value? **A:** A stored value from an earlier version may be missing one
  field; the other still applies.

## Referenced by

website/public/assets/playground/config/constants · website/public/assets/playground/main
