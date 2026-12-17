---
type: module
path: "@root/test-fixtures/stdlib/UsesUiSelectionAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, ui, selection]
aliases: [Uses Ui Selection All]
---

# Uses Ui Selection All

## Purpose and interface

Executable fixture for [[Std Ui Selection]] over a list of 10 rows. Its `main` returns the number of
held assertions.

The fixture checks single selection with an anchor, range extension from the anchor both forward and
backward, and toggling a row out of a range. It covers extension with no anchor, which chooses one row,
and toggling or selecting an out-of-range row, which changes nothing or clears the selection. Keyboard
movement is checked to clamp at both ends of the list and to extend the selection. It covers select
all, clear, and a resize to a shorter list, where rows past the new end drop out, the focus is cleared,
and the anchor is kept. Row activations with a prefix, and keymap commands such as extend-next,
previous, select-all, and select-none, are checked, and an unrelated command such as copy leaves the
selection unchanged.

## Grill Log

- **Q:** When a list shrinks, does the selection keep its anchor? **A:** Yes, the anchor stays while
  the focus is cleared and rows beyond the new length are dropped. The fixture asserts both fields.
- **Q:** Does a command outside the selection vocabulary change the selection? **A:** No. The copy
  command returns the selection as it was, and the fixture asserts that it is unchanged.

## Referenced by

[[Std Ui]] · [[Std Ui Selection]]
