---
type: module
path: "@root/website/dev/live-reload/constants.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, dev, live-reload]
aliases: [Live Reload Constants]
---

# Live Reload Constants

## Purpose

Name the values the development live-reload page uses: the state path it polls, the polling
and retry intervals, the stylesheet extension that allows an in-place swap, the query
parameter that forces a fresh stylesheet address, and the inline style of the panel that shows
a source which does not compile.

## Interface

```
export const STATE_PATH = "/__pudu/reload";
export const POLL_MS = 250;
export const RETRY_MS = 150;
export const STYLE_EXTENSION = ".css";
export const RELOAD_PARAMETER = "reload";
export const PROBLEM_STYLE = { position: "fixed", inset: "0", overflow: "auto", whiteSpace: "pre-wrap", /* and the rest */ };
```

`PROBLEM_STYLE` fixes the panel over the whole page, lets it scroll, and keeps line breaks, so a long
compiler message reads as written.

## Grill Log

- **Q:** Why is the poll interval a quarter of a second rather than longer? **A:** Under what a
  person notices after saving, so the page reflects a change before the reader looks back at it.
- **Q:** Why does the retry interval differ from the poll interval? **A:** While the site is
  starting again it does not answer; retrying sooner than the steady poll keeps the page
  responsive to the restart without a reload.

## Referenced by

website/dev/live-reload/main
