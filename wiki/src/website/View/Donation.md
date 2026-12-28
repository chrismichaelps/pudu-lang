---
type: module
path: "@root/website/src/View/Donation.pudu"
fidelity: Active
tags: [website, view, donation]
aliases: [website View Donation]
---
# Website Donation View

Renders the support page: a dark `Stage` banner titled "Support Pudu" whose action is one external donation link,
and one body paragraph saying that donations are optional and that the language, the documentation and the
API search stay available to every reader. The page holds no script and no drawing.

The donation destination is a constant of [[website Constants]]. The page collects no payment details and reads
no request data.

## Interface

| Item | Purpose |
| --- | --- |
| `page` | the support page for a site URL |

## Invariants

- The only external link is the donation constant, opened with `noopener`.
- The page states that support is optional.

## Grill Log

- **Q:** Are payment details collected by the Pudu website? **A:** No. The page links one fixed external
  destination and collects no payment details.
- **Q:** Does the donation prompt interrupt documentation or search? **A:** No. Support appears on this page
  and in the footer's support link only.

Resolved Grill Log: the support page is a dark banner with one link and one statement that support is optional.

## Referenced by

[[website Site]] · [[website View Banner]] · [[website Constants]]
