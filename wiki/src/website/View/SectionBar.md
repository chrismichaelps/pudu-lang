---
type: module
path: "@root/website/src/View/SectionBar.pudu"
fidelity: Active
tags: [website, view, layout, navigation]
aliases: [website View SectionBar]
---
# Website View SectionBar

The bar that opens a page of a group. A group is a set of pages that belong together: Community, About,
Download and Multiplatform. The bar names the group and lists its pages as links, with the current page marked
`aria-current`.

Each group carries a `classes` field, which the bar adds to its own class. Three groups use no extra class. The
Multiplatform group adds `section-bar-stage` and `on-dark`, so its bar sits on the dark ground of that page's
banner.

`bar` takes the path of the page being built. It returns the group's bar when the path is one of its pages and
nothing otherwise, so pages outside the groups carry no bar. [[website View Layout]] places the bar before the
banner of every page. The Multiplatform group lists its sections as fragments of its own page, such as
`/multiplatform#run`.

## Interface

| Item | Purpose |
| --- | --- |
| `bar` | the bar for the group that holds a path, or nothing |

## Invariants

- A path belongs to at most one group; the first group that lists it is the one shown.
- Each group's pages are the links of that bar, in the order the group lists them.
- The `classes` of a group are appended to `section-bar`; a group with none adds nothing.
- The bar holds no script.

## Grill Log

- **Q:** Give every page a bar? **A:** No. _Rationale:_ a bar only helps readers move between pages of one
  group; a page outside every group has no siblings to show. _Rejected:_ one bar for the whole site, which
  duplicates the masthead.
- **Q:** Mark the current page with a class or with `aria-current`? **A:** `aria-current`. _Rationale:_ the
  state is read by assistive technology, and the style follows from it. _Rejected:_ a class alone.
- **Q:** Give the Multiplatform bar the dark ground? **A:** Yes, through its group's classes. _Rationale:_ that
  page's banner is dark, so its bar continues the same ground. _Rejected:_ a light bar under a dark banner.

Resolved Grill Log: the bar is built per path from a fixed list of groups, each with its own extra classes,
marks the current page, and is absent for pages that belong to no group.

## Referenced by

[[website View Layout]] · [[website View Masthead]] · [[website View Multiplatform]] · [[src/website/_MOC|Website source]]
