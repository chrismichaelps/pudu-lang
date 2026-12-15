---
type: module
path: "@root/test-fixtures/stdlib/UsesUiToolkitAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, ui, desktop, theme, motion, history, virtual, keymap]
aliases: [Uses Ui Toolkit All]
---

# Uses Ui Toolkit All

## Purpose and interface

Executable fixture for the wider [[Std Ui]] toolkit: desktop signal decoding, the screen update path,
theme contrast and mixing, motion curves, undo history, virtual list windows, and keymap normalization.
Its `main` combines six group counts into one integer:
`desktop() * 10000000000 + theme() * 100000000 + motion() * 1000000 + history() * 10000 + virtual() * 100 + keymap()`.

The desktop group decodes a signal text with every record kind, skipping unknown and malformed lines,
and checks that a state change re-renders with damage only when the state differs. A display session is
driven only when `PUDU_DESKTOP_DRIVE` is `1`. A pump duration of -1 is refused with an invalid-pump-duration error.

The theme group checks the contrast ratio of black on white, the luminance endpoints, the contrast audit
of both shipped themes, and that a new accent brings a readable foreground. The motion group checks a
linear transition before, midway through, and after its interval, that every curve is anchored at 0 and
1, that an underdamped spring overshoots while a critically damped one does not, and that retargeting
continues from the current value. The history group checks a bounded undo and redo stack, a branch that
drops undone states, and an amend that records no step. The virtual group checks visible windows over a
large list, offsets for varying heights, and scrolling that moves as little as possible. The keymap group
checks chord normalization, platform resolution of the `mod` modifier, symbolic labels on Apple platforms,
conflict reporting, and a handler that plugs a keymap into a screen.

## Grill Log

- **Q:** Why is the desktop session driven only under an environment flag? **A:** Driving needs a real
  display. The fixture asks for one only when the run has promised it. The refused pump duration is checked
  on every run, with no display needed.
- **Q:** Should a contrast audit pass for both shipped themes? **A:** Yes. The fixture requires an empty
  failure list for light and dark, so a palette change that drops a foreground below the threshold fails.

## Referenced by

[[Std Ui]] · [[Std Ui Desktop]] · [[Std Ui Theme]] · [[Std Ui Motion]] · [[Std Ui History]] · [[Std Ui Virtual]] · [[Std Ui Keymap]]
