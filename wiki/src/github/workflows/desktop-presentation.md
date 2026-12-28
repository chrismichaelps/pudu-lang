---
type: module
path: "@root/.github/workflows/desktop-presentation.yml"
fidelity: Active
aliases: [Desktop Presentation CI]
tags: [module, test, delivery, desktop]
---
# Desktop Presentation CI

Run [[Desktop Presentation Gate]] on the current macOS image (the 14 image was retired) for changes to the native boundary, native tests, runner
or this workflow; full-screen and miniaturize transitions stay local because they need a live session. Checkout and the existing runner toolchain suffice; no compiler dependency
build or desktop automation is required. It runs on pull requests and on pushes to `dev`.

## Resolved Grill Log

- **Q:** Rely on Linux to validate native drawing? **A:** No; execute the system graphics boundary.
- **Q:** Rebuild the full language to check row orientation? **A:** No; compile the actual adapter directly.
- **Q:** Why does a feature-branch push not run this workflow? **A:** A branch is checked by its pull request; running again on its push checked the same commit twice and held macOS machines (refs #1347).

## Referenced by

[[Desktop Presentation Gate]] · [[Desktop Presentation Delivery]]

## Run concurrency (#1321)

A newer push to a pull request replaces that pull request's run. Push runs are not cancelled.
