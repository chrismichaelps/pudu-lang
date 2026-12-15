---
type: module
path: "@root/test-fixtures/desktop/Packages.pudu"
fidelity: Active
aliases: [Desktop Packages Fixture]
tags: [module, test, desktop, packaging]
---
# Desktop Packages Fixture

Writes the `.deb`, `.rpm`, NSIS and MSI formats one at a time under `PROBE_DIR`, printing `wrote`,
`missing` (a tool not installed) or `failed` for each, then requires a configuration with an
invalid identifier to be refused. The gate validates what was written with each format's own tool.

## Grill Log

- **Q:** Why does a missing packaging tool report `missing` rather than failing? **A:** A host without a packaging tool has not failed the packager. Reporting `missing` lets the gate run on every runner.
- **Q:** Why validate each written package with its own format's tool? **A:** A file that is written but malformed would pass a byte check. Each format's own tool confirms the package.
- **Q:** Why require a configuration with an invalid identifier to be refused? **A:** Configuration is checked before any format is written, so a bad identifier never reaches a packager.

## Referenced by

[[Desktop Webview Gate]] · [[Std Desktop Bundle]]
