---
type: module
path: "@root/website/src/View/Banner.pudu"
fidelity: Active
tags: [website, view, banner]
aliases: [website View Banner]
---
# Website View Banner

The page banner: the heading area at the top of a page. A banner holds an optional label, one `h1`, an
optional lead, and whatever the caller places under them. `banner` builds it; `heading` builds the smaller
heading of a page inside a section, which has no lead.

`BannerKind` is closed with two members. `Plain` sits on the page's own ground. `Stage` sits on the dark
ground and is used for a dark opening. The class of each kind comes from a const map, so a view names a
kind and never writes classes.

The banner carries no script and no request data. It draws nothing of its own; a background belongs to the
view that places the banner.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `BannerKind` | closed kind | `Plain` or `Stage` |
| `className` | function | the class of a kind's outermost element |
| `banner` | function | the page banner from a kind, a label, a title, a lead, and extra nodes |
| `heading` | function | the heading of a page inside a section |

## Invariants

- One `h1` per page, always inside the banner or the heading.
- A label, a lead, and extra nodes are each optional; an empty one renders nothing.
- Colours come from the stylesheet; the banner writes no inline style.

## Grill Log

- **Q:** Give each page its own heading markup? **A:** No. _Rationale:_ one component keeps the title
  hierarchy and spacing identical across the site. _Rejected:_ per-view headings.
- **Q:** Put a drawing inside the banner? **A:** No. _Rationale:_ a background is a property of the view
  that places the banner, so the banner stays text. _Rejected:_ a scene element in the banner.

Resolved Grill Log: one banner component carries a label, one title, an optional lead and extra nodes, on
a plain or a dark ground.

## Referenced by

[[website View Home]] · [[website View Donation]] · [[website View Dynamic]] · [[website View Layout]] · [[website View Documentation]] · [[website View Download]] · [[website View Document]]
