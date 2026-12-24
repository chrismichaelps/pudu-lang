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
build or desktop automation is required. Include PRs and pushes to dev/feature branches.

## Resolved Grill Log

- **Q:** Rely on Linux to validate native drawing? **A:** No; execute the system graphics boundary.
- **Q:** Rebuild the full language to check row orientation? **A:** No; compile the actual adapter directly.

## Referenced by

[[Desktop Presentation Gate]] · [[Desktop Presentation Delivery]]

## Run concurrency (#1321)

The workflow holds one concurrency group per pull request, so a new push cancels the run of the commit it replaces. Runs for `dev` and `main` keep their own group and are not cancelled.
