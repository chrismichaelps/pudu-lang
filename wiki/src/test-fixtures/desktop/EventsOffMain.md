---
type: module
path: "@root/test-fixtures/desktop/EventsOffMain.pudu"
fidelity: Active
aliases: [Desktop Events Off Main Fixture]
tags: [module, test, desktop]
---
# Desktop Events Off Main Fixture

## Purpose and interface

Start a worker with `Std.Concurrent` and ask it for the web view events. The platform refuses a call made away from the main thread, so the program prints `events refused:` followed by the explanation of the problem. If the call were answered, it would print `events answered` with the count. The program exits 0 when the worker finishes, whichever answer it gives.

## Grill Log

- **Q:** Why is the refusal printed rather than treated as a failed exit? **A:** Resolved 2026-12-24. The gate checks the printed text, so the refusal is part of the observed behaviour. An exit status alone would not show which answer the program gave.

## Dependencies and consumers

Uses [[Std Desktop Webview]] and [[Std Concurrent]]. Consumed by [[Desktop Webview Gate]], once through the interpreter and once as a native program, on macOS without a window.

## Referenced by

[[Desktop Webview Gate]] · [[Desktop Window Loop Fixture]]
