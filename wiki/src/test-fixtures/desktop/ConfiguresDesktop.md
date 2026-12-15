---
type: module
path: "@root/test-fixtures/desktop/ConfiguresDesktop.pudu"
fidelity: Active
aliases: [Desktop Configure Fixture]
tags: [module, test, desktop]
---
# Desktop Configure Fixture

Calls `desktopConfigure` with a token that names no window: once per refused setting (density
below and above range, a negative limit, a limit past the platform bound, an inverted minimum,
a half or negative aspect ratio), printing each failure message, then once with valid settings,
printing only that it failed. Refusals are decided before any window is looked up, so the
output is identical on every target.

## Grill Log

- **Q:** Why use a token that names no window? **A:** Refusals are decided before any window is looked up, so the refusal output is identical on every target.
- **Q:** Why expect the valid call to fail? **A:** The valid settings pass validation and reach the window lookup, which fails for an unknown token. The fixture shows that validation accepted them.

## Referenced by

[[Desktop Configure Gate]]
