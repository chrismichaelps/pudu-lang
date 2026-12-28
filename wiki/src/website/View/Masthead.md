---
type: module
path: "@root/website/src/View/Masthead.pudu"
fidelity: Active
tags: [website, view, layout]
aliases: [website View Masthead]
---
# Website View Masthead

The top bar of every page: the logo, the primary entries, the search link and the phone menu. The bar is prebuilt once per section
while the site compiles, so every page of a section receives the same markup.

Each entry is a link. An entry with a menu also opens a list of links; the list opens while the pointer is over the entry or the
focus is on it or inside it. Narrow screens use a native disclosure that lists the same entries as links, so the phone menu works
without script.

The Solutions entry opens first with the Multiplatform page, then the solution pages, and last the PUDA story under the name Machine learning. The Community entry lists the community page, the blog, and the rest of the community's pages. The current entry carries
`aria-current`. The search link goes to `/search` and opens the finder of [[website View Finder]] when script is present.

Added in the video lessons work: the Docs section menu lists "Video lessons", and the `/lessons` address and its lesson pages belong to the Docs section.

## Interface

| Item | Purpose |
| --- | --- |
| `masthead` | the bar for the page at one path, prebuilt per section |
| `START_PATH` | the path of the Get started action |
| `SectionKind` | the closed kind of sections the entries belong to, `Elsewhere` included |

`/multiplatform` belongs to the Solutions section by its own path, so the entry stays current on that page. The blog and every post
belong to the Community section, both by path and by the `/blog/` prefix, so the Community entry stays current on the blog.

## Invariants

- The markup of each section is built once at compile time and then reused.
- The phone menu uses native disclosure and needs no script.
- The search link always resolves to `/search`.

## Grill Log

- **Q:** Render the masthead per request? **A:** No. _Rationale:_ the bar is the same for every page of a section, so rendering it per request repeats work with no change in output. _Rejected:_ a run-time render keyed by path.
- **Q:** Open entry menus by click? **A:** No. _Rationale:_ pointer and focus open them, which a keyboard reader and a pointer reader both reach without a second control. _Rejected:_ a click-only toggle.
- **Q:** File the blog under Community or under its own entry? **A:** Under Community, by path and by prefix, so the blog's pages mark the Community entry as current.

Resolved Grill Log: the masthead is prebuilt per section, marks the current entry, opens menus on pointer or focus, and offers a native phone list.

## Referenced by

[[website View Layout]] · [[website View SectionBar]] · [[website View Footer]] · [[website View Finder]] · [[website View Blog]]
