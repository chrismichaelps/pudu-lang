---
type: test
path: "@root/website/src/Test/Sheets.pudu"
fidelity: Active
tags: [website, test, assets]
aliases: [website test Sheets]
---
# Website Test Sheets

Reads a stylesheet as the site serves it through [[website Service Assets]], and returns its text, or
nothing when the sheet is missing. The suite uses it to check that the joined sheets contain the layers
they must, in order, and that no comment or insignificant whitespace is served.

## Grill Log

- **Q:** Compare served sheets with the source files? **A:** No. _Rationale:_ the served text is what a
  reader's browser receives, so it is the thing to check. _Rejected:_ a diff against the source layers.

Resolved Grill Log: the sheet check reads the served bytes.

## Referenced by

[[website Service Assets]] · [[website test Website]] · [[src/website/_MOC|Website source]]
