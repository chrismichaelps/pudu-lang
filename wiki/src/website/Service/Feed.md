---
type: module
path: "@root/website/src/Service/Feed.pudu"
fidelity: Active
tags: [website, service, blog, feed]
aliases: [website Service Feed]
---
# Website Service Feed

The blog as an RSS 2.0 document. `PATH` is `/blog/feed.xml`, and the document is served as `MEDIA_TYPE`,
`application/rss+xml; charset=utf-8`.

`document` builds the channel from the site URL and the blog. The channel carries the blog's name and
description from [[website Constants]], its address, and the language `en`. Each post is one item, newest first,
with its title, its link, a `guid` equal to the link, its `pubDate` from `Posts.stamped`, the label of its
category, and the article's summary as its description. The document is built as an XML tree and encoded by the
XML module, so the encoder escapes the text and a summary containing markup stays text.

The router serves the feed from the loaded blog at request time. The prerender also writes it as a file with the
other fixed files, so the static output holds the same bytes. The sitemap leaves it out because the sitemap lists
pages. Every page names the feed in its head as an alternate link, through [[website View Layout]].

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `PATH` | const | the address of the feed |
| `MEDIA_TYPE` | const | the media type the feed is served as |
| `document` | function | the feed text for a site URL and blog |

## Invariants

- The feed holds one item per post, in the blog's order.
- Each item's link is the post's canonical address, the same address its page uses.
- Text is escaped by the XML encoder, never by string joining.

## Grill Log

- **Q:** Offer an email subscription? **A:** No. Nothing in this site can send mail, so the blog offers a link to X and the RSS feed.
- **Q:** Build the feed by joining strings? **A:** No. The XML module builds and encodes the tree, so a title or summary that holds a markup character cannot break the document.
- **Q:** Why is the feed also a static file? **A:** The prerender writes the fixed files beside the pages, so the static output holds the feed and a reader is served the same bytes whichever host answers.

Resolved Grill Log: the feed is the blog as RSS 2.0, built through the XML module, with the same posts, dates and addresses as the pages.

## Referenced by

[[website Web Routes]] · [[website Prerender]] · [[website Service Blog]] · [[website View Blog]] · [[website View Channels]] · [[website View Layout]] · [[website blog suite]] · [[src/website/_MOC|Website source]]
