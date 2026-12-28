---
type: module
path: "@root/website/dev/live-reload/main.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, dev, live-reload]
aliases: [Live Reload Page]
---

# Live Reload Page

## Purpose and interface

Keeps a page showing the site as it is on disk while `pudu run --watch` serves it. The site
reports which start of it is serving; when that number moves, the page either reloads or, when
the only change was to stylesheets, swaps them in place so scroll position and typed input are
kept. Imports its values from website/dev/live-reload/constants.

While the site reports a problem, the page shows it in a panel over the content, set as text. The
panel is removed when the report is empty, and the page keeps asking throughout.

## Grill Log

- **Q:** Why may only the next start be taken in place? **A:** Across several starts a change
  that needed a reload may be among those the page never saw, so only a single-step move whose
  changed files are all stylesheets avoids a reload.
- **Q:** Why does each stylesheet get a successor before the old one is removed? **A:** The page
  is never shown unstyled between the two; the old link is removed on the new link's load event.
- **Q:** Why does a hidden tab stop asking? **A:** A tab nobody is looking at asks nothing, and
  asks at once when it becomes visible again.
- **Q:** Why is the problem set as text rather than markup? **A:** Compiler messages quote source
  text, which may contain markup characters; the panel shows them exactly as written.

## Referenced by

website/dev/live-reload/constants
