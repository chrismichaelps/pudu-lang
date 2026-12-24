---
type: module
path: "@root/website/src/View/Channels.pudu"
fidelity: Active
tags: [website, view, community]
aliases: [website View Channels]
---
# Website View Channels

The project's channels: the source repository, the discussions and the issue tracker. The channels are
defined once as a list of icon, title, description and target, and the list now holds four: the
source repository, the discussions, the issue tracker and the project's X account, and two views are built from that list.

`links` returns the channels as a row of icon links for the footer. Each icon carries the channel's title
as its label. `cards` returns a section of cards for the community page, each with its icon, title and
description; the cards open in a new context with `noopener`.

The X account is `SOCIAL_URL` in [[website Constants]], and every target is a constant of that module, so no channel address comes from request data.

## Interface

| Item | Purpose |
| --- | --- |
| `links` | the channels as icon links, for the footer |
| `cards` | the channels as a section of cards, for the community page |

## Invariants

- The channel list is the only source for both views, so the footer and the cards agree.
- Every channel target is a constant: the repository address, its discussions and issues, or the X account.
- The footer row and the cards name the channels in the same order.

## Grill Log

- **Q:** Show the channels as text links in the footer? **A:** No, as icons. _Rationale:_ the footer already
  carries a row of text links, and the icons name each channel without lengthening it. _Rejected:_ a second
  text list.
- **Q:** Keep the cards and the footer in separate lists? **A:** No. _Rationale:_ one list keeps the two
  views from drifting apart. _Rejected:_ two hand-written lists.

Resolved Grill Log: one channel list feeds an icon row in the footer and a card section on the community page.

## Referenced by

[[website View Footer]] · [[website Constants]] · [[src/website/_MOC|Website source]]
