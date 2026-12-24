---
type: module
path: "@root/website/src/View/Tone.pudu"
fidelity: Active
tags: [website, view, tone]
aliases: [website View Tone]
---
# Website View Tone

The colours a note or a declaration kind is marked with. `ToneKind` is a closed kind: `Blue`, `Orange`,
`Green` and `Red`. Each tone has a full colour and a pale one in the stylesheet.

`className` returns the class that carries a tone to the stylesheet, from a const map. A view writes the
class; it never writes a colour.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `ToneKind` | closed kind | the four tones |
| `className` | function | the class of a tone |

## Invariants

- Colour lives only in the stylesheet; this module holds class names.
- Every tone has a class.

## Grill Log

- **Q:** Pass colours inline? **A:** No. _Rationale:_ a tone keeps the full and pale shades together in
  one place, so light and dark themes change together. _Rejected:_ inline style attributes.

Resolved Grill Log: a tone is a class name from a const table, and the stylesheet owns its colours.

## Referenced by

[[website View Documentation]] · [[website View Packages Frame]] · [[website public styles]] · [[src/website/_MOC|Website source]]
