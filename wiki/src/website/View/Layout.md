---
type: module
path: "@root/website/src/View/Layout.pudu"
fidelity: Active
tags: [website, view, html, layout]
aliases: [website View Layout]
---
# Website View Layout

Builds the shared document shell: the head, the metadata, the masthead, the section bar, the page's banner and content, and the
footer. Every page is one `Page` record. Its `title`, `description`, `path`, `indexable` flag and structured data go to the head;
its `sheets`, `scripts`, `banner`, `frame` and `content` go to the body.

`FrameKind` is closed with two members. `Column` centres the content. `Reference` runs the content from the window's edge, with room
for the library tree beside it. The class of each frame comes from a const map.

`page` builds a document: the skip link, the masthead, the main element holding the section bar, the banner, the framed content, then
the footer. `workspace` builds a tool page with the masthead and no footer. Both load the finder dialog and its script.

The head links the favicon sizes, the manifest, the theme colour, the blog's feed as an alternate feed, the common stylesheet and the
page's own sheets. It preloads the two self-hosted fonts, Inter and JetBrains Mono. Scripts are module scripts, loaded in the order the
page names them.

Added in the video lessons work: the page record has an `image` field, which a page sets for its link preview. It is empty for the site's own image.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `FrameKind` | closed kind | `Column` or `Reference` |
| `Page` | record | the head and body of one page |
| `listed` | function | a page search engines may list, with nothing on it |
| `unlisted` | function | a page search engines are asked to skip |
| `page` | function | a document with masthead and footer |
| `workspace` | function | a tool page with masthead only |

## Invariants

- The main element has the id `content`, which the skip link targets.
- The fonts preloaded are the ones the stylesheet names; no other face is preloaded.
- The finder script loads on every page, before the page's own scripts.
- The section bar comes before the banner, so a group's pages sit above the opening.
- Every page names the feed in its head, so a feed reader finds the blog from any address.

## Grill Log

- **Q:** Carry a dark surface to the end of the page? **A:** No. The dark ground belongs to the banner only; the body after it is light. _Rationale:_ a dark band that ran through every section split the page in two. _Rejected:_ a `Stage` frame kind.
- **Q:** Preload the fonts from each page? **A:** Yes, both faces. _Rationale:_ text is the first thing a reader needs, and the fonts are self-hosted, so the preload stays on the site's own origin.
- **Q:** Name the feed on every page? **A:** Yes. A reader who finds any page can subscribe to the blog from its head, which is the only subscription the site offers.

Resolved Grill Log: one shell builds every page; a frame sets the content's width, and the banner alone carries the dark ground.

## Referenced by

[[website View Masthead]] · [[website View SectionBar]] · [[website View Footer]] · [[website View Banner]] · [[website View Finder]] · [[website Service Assets]] · [[website View Home]] · [[website View Documentation]] · [[website Seo]] · [[website Service Feed]] · [[src/website/_MOC|Website source]]
