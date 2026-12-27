---
type: module
path: "@root/test/desktop-webview.mjs"
fidelity: Active
aliases: [Desktop Webview Gate]
tags: [module, test, desktop, webview]
---
# Desktop Webview Gate

## Purpose and algorithm

Run [[Desktop Modules Fixture]] and require every check to pass; run the bridge's own tests
([[Pudu JS Bridge Test]]) and require [[Desktop Bridge Generator]] to find the embedded module
unchanged; generate the Notes example's TypeScript module and require its typed commands, stream
and events, and type-check it with `tsc --strict` where installed; compile and run
[[Webview Records Test]]; serve [[Desktop Updates Fixture]]'s release over a local HTTP server and
require every update outcome line; run [[Desktop Packages Fixture]] and validate its `.deb` with
`dpkg-deb`, its `.rpm` with `rpm -K` and `rpm -qlp`, its NSIS installer when `makensis` can compile
a probe script, and its MSI when `wix` exists. On macOS, without opening a window, run [[Desktop Events Off Main Fixture]] through the interpreter and natively, and require each to print `events refused: ` with its status 0, since a request for events away from the main thread is refused rather than answered empty. On macOS with `PUDU_DESKTOP_DRIVE=1`, run the Notes
example's self-test in a live WebView, and build the window fixtures natively as well, requiring the same checkpoints from the native programs as from the interpreter. It also checks that an application importing [[Std Desktop App]] loads no server
module: a program that reaches the codec, the archive or the update path loads no HTTP server.

## Grill Log

- **Q:** Why probe `makensis` with an empty script before trusting it? **A:** A broken installation
  can answer its version and still crash on any input; the probe tells a broken tool from a broken
  generated script, and CI on Linux, where the tool works, always requires the installer.

## Referenced by

[[Repository Gates]] · [[Std Desktop App]] · [[architecture/DESKTOP-WEBVIEW]]

Resolved Grill Log: on a live macOS run also require [[Desktop Window Loop Fixture]] to report
both window checkpoints and return after IPC close; preserve the existing Notes self-test.

Resolved Grill Log: run [[Desktop Application Isolation Fixture]] through the live compiler and
require writer/reader checkpoints plus completion. Any failed checkpoint exits unsuccessfully.
