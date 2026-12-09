---
type: module
path: "@root/editors/sublime/Comments.tmPreferences"
fidelity: Active
tags: [editor, sublime, comments]
aliases: [Sublime Comments]
---
# Sublime Comments

The Sublime Text comment preferences for Pudu. It is a `.tmPreferences` property list scoped to
`source.pudu` that defines three shell variables used by the comment commands: a line comment
start, and a block comment start and end.

## Purpose

Let Sublime's Toggle Comment and block comment commands insert the same markers the language uses.

## Interface

Shell variables under `settings`:

| Name | Value |
| --- | --- |
| `TM_COMMENT_START` | `// ` (with trailing space) |
| `TM_COMMENT_START_2` | `/*` |
| `TM_COMMENT_END_2` | `*/` |

## Behaviour

- Sublime reads these variables for every buffer whose scope is `source.pudu`.
- The line form is the first entry, so toggling a line comment uses `//`.

## Prohibited Paths

- Never add a `///` line variant here. Toggling would then insert documentation markers into
  ordinary code, so `///` is left to the editor's own continuation.

## Grill Log

- **Q:** Why does the line comment carry a trailing space? **A:** Toggle Comment inserts the start
  marker as written, and the trailing space separates the marker from the commented text.
- **Q:** Why define block markers at all? **A:** Pudu has `/* */` block comments, and the block
  command needs its pair to wrap a selection.

## Referenced by

[[Sublime Grammar]] · [[src/_MOC]]
