---
type: module
path: "@root/examples/desktop/Notes/frontend/main.js"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Desktop]]"
tags: [module, example, desktop, frontend]
aliases: [Notes Script]
---

# Notes Script

## Purpose and interface

Browser script for the Notes desktop example. It reads the bridge from `window.__pudu` and wires the Save
button to `invoke('save', {title, body})`. On success the status line shows the saved title and word count.
On failure it shows `kind: message` from the error. The file also defines `selfTest`, which runs only when the
page URL has a `self-test` query. It exercises each bridge path once and reports the results through a
`checkpoint` command: typed results, decode failure, handler failure, unknown command, a channel with
progress values and a close, binary round trip, a frozen bridge, a refused forged request, and computed
background colour.

## Grill Log

- **Q:** Why does the self-test run from a query string and not always? **A:** Normal use should not trigger
  checks against the save command. The test runs only when the page is opened with `self-test` in the query.
- **Q:** Why is a forged request expected to return 403? **A:** The bridge is meant to accept calls only
  from its own page, so a direct POST to the IPC path must be refused and the self-test asserts that.

## Referenced by

examples/README · index.html · style.css
