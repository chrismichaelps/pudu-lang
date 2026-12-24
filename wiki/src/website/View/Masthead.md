---
type: module
path: "@root/website/src/View/Masthead.pudu"
fidelity: Active
tags: [website, view, layout]
aliases: [website View Masthead]
---
# Website View Masthead

The top bar of every page: the logo, the primary entries, the search link and the phone menu. The bar is
prebuilt once per section while the site compiles, so every page of a section receives the same markup.

Each entry is a link. An entry with a menu also opens a list of links; the list opens while the pointer is
over the entry or the focus is on it or inside it. Narrow screens use a native disclosure that lists the
same entries as links, so the phone menu works without script.

The Solutions entry opens first with the Multiplatform page, then the solution pages. The current entry carries
`aria-current`. The search link goes to `/search` and opens the finder of
[[website View Finder]] when script is present.

## Interface

| Item | Purpose |
| --- | --- |
| `masthead` | the bar for the page at one path, prebuilt per section |
| `START_PATH` | the path of the Get started action |
| `SectionKind` | the closed kind of sections the entries belong to, `Elsewhere` included |

`/multiplatform` belongs to the Solutions section by its own path, so the entry stays current on that page.

## Invariants

- The markup of each section is built once at compile time and then reused.
- The phone menu uses native disclosure and needs no script.
- The search link always resolves to `/search`.

## Grill Log

- **Q:** Render the masthead per request? **A:** No. _Rationale:_ the bar is the same for every page of a
  section, so rendering it per request repeats work with no change in output. _Rejected:_ a run-time render
  keyed by path.
- **Q:** Open entry menus by click? **A:** No. _Rationale:_ pointer and focus open them, which a keyboard
  reader and a pointer reader both reach without a second control. _Rejected:_ a click-only toggle.

Resolved Grill Log: the masthead is prebuilt per section, marks the current entry, opens menus on pointer
or focus, and offers a native phone list.

## Referenced by

[[website View Layout]] · [[website View SectionBar]] · [[website View Footer]] · [[website View Finder]]
