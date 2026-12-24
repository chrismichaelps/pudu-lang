---
type: module
path: "@root/website/src/View/Docs.pudu"
fidelity: Active
tags: [website, view, documentation]
aliases: [website View Docs]
---
# Website View Docs

Renders the documentation. `index` lists every chapter as cards, under the group that opens with it. `page`
renders one chapter in the reference frame of [[website View Layout]]: a page list beside the article and an
"On this page" contents column beside that.

- **Page list.** The chapters in their groups, with the current chapter marked `aria-current="page"`. On a
  narrow screen the list is a closed disclosure at the top of the article, summarised as "All documentation
  pages", so the article comes first.
- **Article.** A breadcrumb back to `/docs`, the title, and a metadata list: author, the release the
  documentation describes, and on a chapter the link that edits its Markdown on GitHub. The body is the
  blocks [[website View Markdown]] produced, followed by previous and next links.
- **Contents.** The chapter's level-two and level-three headings as links to their anchors. The list is
  plain links; the contents script marks the section being read. From 1000px wide the list stands beside
  the article. On anything narrower it is hidden there and the same list appears above the article, in a
  `details` element with the summary "On this page". Both lists come from `sectionLinks`, to `CONTENTS_DEPTH`.
- **Scripts.** Each chapter loads `docs/tree.js`, `docs/contents.js` and `docs/copy.js`. Without them the
  page is complete and readable.

The index says that every example is a complete program that runs as written. A chapter's description is its
summary, or its title when the summary is empty.

## Interface

| Item | Purpose |
| --- | --- |
| `INDEX_PATH` | the address of the documentation front page, `/docs` |
| `index` | the front page, listing every chapter by group |
| `page` | one chapter by slug, or nothing when no chapter has that address |

## Invariants

- Page addresses are one segment below `/docs/`, while API symbols are three, so the two never share a route.
- Group titles open at the chapter named in the group table; a chapter absent from the table opens no group.
- The contents list holds only headings of level two and three.

## Grill Log

- **Q:** Does the page list need a script on narrow screens? **A:** No. A closed disclosure holds the same
  links, so the chapter being read comes first. _Rejected:_ a script-driven drawer.
- **Q:** Show the contents above the article on narrow screens? **A:** Yes, folded. _Rationale:_ with no room
  beside the article, the list must still be reachable without script, and a closed disclosure keeps the
  chapter's text first. _Rejected:_ hiding the contents on narrow screens, which loses the section links.
- **Q:** Put the contents inside the article? **A:** No. _Rationale:_ a separate column lets a reader jump
  without scrolling back to the top of the page. _Rejected:_ contents at the head of the article.

Resolved Grill Log: chapters render in a reference frame with the list on the left and the contents on the
right; the list folds on narrow screens without a script.

## Referenced by

[[website Site]] · [[website View Layout]] · [[website View Documentation]] · [[website Service Docs]]
