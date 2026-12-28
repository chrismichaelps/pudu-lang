---
type: module
path: "@root/website/src/View/Contents.pudu"
fidelity: Active
tags: [website, view, navigation]
aliases: [website View Contents]
---
# Website View Contents

The "On this page" contents of a page with sections. It is shared by the documentation chapters of [[website View Docs]]
and the posts of [[website View Blog]], so both list their sections the same way.

`beside` is the contents column for a wide screen: an `aside` of class `docs-toc`, with the title and a list of
links. `folded` is the contents for a narrow screen: a closed `details` element above the body, summarised "On this
page". It answers nothing when the page has no sections. Both lists hold the headings of level three or less, and
each link goes to the heading's anchor. Each item carries the class `toc-level-` and its level.

The links work without a script. The contents script marks the section being read, when it is loaded.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `CONTENTS_DEPTH` | const | the deepest heading the contents name |
| `beside` | function | the contents column for a wide screen |
| `folded` | function | the closed contents above the body on a narrow screen |

## Invariants

- Only headings of level three or less appear.
- Each link goes to an anchor the article's body defines.
- A page without sections has no folded contents.

## Grill Log

- **Q:** Keep one module for both kinds of page? **A:** Yes. Chapters and posts hold the same kind of section list, and two copies would drift apart.
- **Q:** Fold the contents above the body on a narrow screen? **A:** Yes. With no room beside the body, the list must stay reachable without a script, and a closed disclosure keeps the text first.

Resolved Grill Log: one contents module lists the sections of a chapter or a post, beside the body on a wide screen and folded above it on a narrow one.

## Referenced by

[[website View Docs]] · [[website View Blog]] · [[src/website/_MOC|Website source]]
