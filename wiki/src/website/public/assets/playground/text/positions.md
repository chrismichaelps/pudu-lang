---
type: module
path: "@root/website/public/assets/playground/text/positions.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, text]
aliases: [Playground Text Positions]
---

# Playground Text Positions

## Purpose and interface

Converts between offsets in a program and the lines and characters the language server counts.

- `positionAt(text, offset)` and `offsetAt(text, position)`: offset to and from line and character.
- `lineStartOf(text, offset)`, `lineEndFrom(text, offset)`, `lineText(text, line)`, `countLines(text)`.
- `columnOf(line, character)`: the column a character is drawn in, where a tab reaches the next tab stop.
- `characterAtColumn(line, column)`: the character drawn in a column, or -1 past the end of the line.

## Algorithm

Both the server and a text area count UTF-16 units, so offsets and characters are compared without conversion. Positions past the end
of a line are clamped to the line end. A character past the end of its line still occupies its column count, so a caret placed beyond the
text lands at the right column.

## Negative Logic (Prohibited Paths)

- No position is converted through a byte count; the text area's own unit is the only one used.

## Grill Log

- **Q:** Why count tab stops at the tab width? **A:** The editor draws a tab to the next stop, so a column that ignores tabs would place marks
  and the caret one column off on any indented line.
- **Q:** Why clamp rather than fail on an out-of-range offset? **A:** Answers can arrive for text a moment older; clamping keeps the nearest valid
  place rather than discarding the answer.

## Referenced by

website/public/assets/playground/editor/geometry · website/public/assets/playground/editor/editing
