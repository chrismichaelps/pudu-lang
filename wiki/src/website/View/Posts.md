---
type: module
path: "@root/website/src/View/Posts.pudu"
fidelity: Active
tags: [website, view, blog]
aliases: [website View Posts]
---
# Website View Posts

The parts that draw a post wherever it is listed: the card, the leading post, the cover and the date line. The blog
listing, the home page and the "Read next" block all use these parts, so a post looks the same in each.

`card` is a post as a grid card: its cover, its category, its title, its summary and its date line. `cards` maps
`card` over a list. `leading` is the post drawn across the page, with its cover beside its words, and the words
are its category, title, summary, date line and a "Read the post" action.

A cover is the post's few words set over its category's pattern. The pattern is the class `cover-<slug>`, which
[[website public styles]] lays behind the words. The cover is hidden from assistive technology, since the title
beside it says the same. `coverClass` names the class of a post's category, and the home page uses it to mark the
opening of a post.

`dated` is the date line: a `time` element carrying the date in its ISO form and the reader's form of it, then the
reading time in minutes.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `card` | function | a post as a grid card |
| `cards` | function | a list of posts as cards, in the order given |
| `leading` | function | the post drawn across the top of a listing |
| `coverClass` | function | the class of a post's category pattern |
| `dated` | function | the date line with the reading time |

## Invariants

- Every post is a link to its own address.
- The cover is hidden from assistive technology.
- The `time` element carries the ISO date, so a machine reads the same day a reader sees.

## Grill Log

- **Q:** Put an image on each cover? **A:** No. A cover is a few words over the category's pattern, so a post needs no picture of its own.
- **Q:** Show the reading time? **A:** Yes, beside the date, so a reader chooses a post by how long it takes.

Resolved Grill Log: one set of parts draws a post in every place it is listed, and the cover is words over a pattern.

## Referenced by

[[website View Blog]] · [[website View Home]] · [[website Art Motif]] · [[src/website/_MOC|Website source]]
