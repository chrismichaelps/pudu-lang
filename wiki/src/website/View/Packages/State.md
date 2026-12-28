---
type: module
path: "@root/website/src/View/Packages/State.pudu"
fidelity: Active
tags: [website, packages, view]
aliases: [website View Packages State]
---
# Website Package Data States

Shared native UI for package data lists. An empty result is a banner with a title and an explanation,
marked as the empty state. A next-page control, "Load more", is a plain link to the next bounded page.
Beside it sits a status line, hidden until a request runs, with an accessible loading message that the
listing script shows while it fetches. Populated lists keep their rows while more load.

See [[architecture/PACKAGES]] · [[website View Packages Catalog]] · [[Website Package Discussion]].

## Grill Log

- **Q:** Replace the page with a spinner while more results load? **A:** No; keep the loaded rows
  visible and put the loading status beside the next-page action. _Rationale:_ readers can keep
  reading while the next bounded request is pending.

Resolved Grill Log: every list has an accessible empty, loading, or loaded presentation, and a
normal next-page link remains available without script.

## Referenced by

[[Website source]]
