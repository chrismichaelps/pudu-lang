---
type: module
path: "@root/test-fixtures/stdlib/UsesUiControlsAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, ui, controls, navigation]
aliases: [Uses Ui Controls All]
---

# Uses Ui Controls All

## Purpose and interface

Executable fixture for [[Std Ui]] controls and navigation. Its `main` returns
`controls() * 100 + navigation()`.

The controls group builds a settings form of heading, caption, button, toggle, stepper, picker,
progress, text field, and secure field, places it, and checks the accessible names read for each
control. A secure field's value must not appear in any read name. Each control's update function
reads only the events addressed to it, for example a toggle ignores another control's activation, a
stepper clamps to its bounds, a picker ignores an unknown option, and a text field applies typed and
erased text up to its length limit.

The navigation group checks a stack that never pops its root, tab selection that ignores unknown tabs,
a split view that places at least four nodes, alerts, confirmations, and sheets that close on their
choices or on dismissal, and a presented dialog that is drawn over the base view while a press on the
dimmed base reaches nothing.

## Grill Log

- **Q:** Should a secure field's value be checked for presence in the read names? **A:** No, it is
  checked for absence. The fixture asserts the secret text is not in any accessible name, since a
  password must never be read aloud.
- **Q:** Why does a stepper at its maximum still report the maximum? **A:** Increment past the bound
  clamps. The fixture asserts that stepping up from 3 and from 4 both reach the maximum of 4.

## Referenced by

[[Std Ui]] · [[Std Ui Controls]] · [[Std Ui Navigation]]
