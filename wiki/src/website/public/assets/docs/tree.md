---
type: module
path: "@root/website/public/assets/docs/tree.js"
fidelity: Active
tags: [website, frontend, docs, tree]
aliases: [website public assets docs tree]
---
# Website public assets docs tree

Brings the row of the page being read into view in the library's tree. The tree scrolls on its own, so a
module far down it would otherwise open with its row out of sight. Only the tree moves; the page stays
where it is.

Reads `SIDEBAR` and `CURRENT_ROW` from [[website public assets docs constants]].

## Grill Log

- **Q:** Scroll the page as well? **A:** No. _Rationale:_ the reader's place in the text must not move
  when the tree opens. _Rejected:_ scrolling the window to the heading.

Resolved Grill Log: only the tree's own scroll position changes.

## Referenced by

[[website View LibraryNav]] · [[website public assets docs constants]] · [[src/website/_MOC|Website source]]
