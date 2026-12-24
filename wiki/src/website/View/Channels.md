---
type: module
path: "@root/website/src/View/Channels.pudu"
fidelity: Active
tags: [website, view, community]
aliases: [website View Channels]
---
# Website View Channels

The project's channels: the project's X account, the blog, the discussions, the issue tracker, the source repository, and the
RSS feed. The channels are defined once, as a list of icon, title, description and target, and two views are built from that list.

`links` returns the channels as a row of icon links for the footer. Each icon carries the channel's title as its label. A link to
the site is a plain link; a link that leaves the site opens in a new context with `noopener`. `cards` returns a grid of six cards for
the community page, each with its icon, title and description, marked the same way.

Every target is a constant or a path of the site: the X account is `SOCIAL_URL` in [[website Constants]], the blog is `/blog`, the
feed is `/blog/feed.xml`, and the rest are repository addresses. No channel address comes from request data.

## Interface

| Item | Purpose |
| --- | --- |
| `links` | the channels as icon links, for the footer |
| `cards` | the channels as a grid of cards, for the community page |

## Invariants

- The channel list is the only source for both views, so the footer and the cards agree.
- Every channel target is a constant or a path of this site.
- The footer row and the cards name the channels in the same order.

## Grill Log

- **Q:** Show the channels as text links in the footer? **A:** No, as icons. _Rationale:_ the footer already carries a row of text links, and the icons name each channel without lengthening it. _Rejected:_ a second text list.
- **Q:** Keep the cards and the footer in separate lists? **A:** No. _Rationale:_ one list keeps the two views from drifting apart. _Rejected:_ two hand-written lists.
- **Q:** List the blog and the feed as channels? **A:** Yes. The blog and the feed are how a reader follows new work without a mail service, so they sit beside the account on X.

Resolved Grill Log: one channel list feeds an icon row in the footer and a grid of cards on the community page.

## Referenced by

[[website View Footer]] · [[website View Community]] · [[website Constants]] · [[website Service Feed]] · [[src/website/_MOC|Website source]]
