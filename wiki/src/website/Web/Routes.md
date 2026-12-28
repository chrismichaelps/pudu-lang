---
type: module
path: "@root/website/src/Web/Routes.pudu"
fidelity: Active
tags: [website, http, routing]
aliases: [website Web Routes]
---
# Website Web Routes

Maps every path of the complete site to its message. Each page is a `Messages` value sent to the mediator, so validation,
logging and failure handling apply to every page the same way. Routes are assembled in one list: the playground's routes
first, then the site's pages, then the assets and the package pages. Anything unmatched is the missing page.

Pages: `/` (home), `/search`, `/modules`, `/module/:module`, `/docs`, `/docs/:page`, `/docs/:module/:kind/:name`, `/download`,
`/releases`, `/multiplatform`, `/community`, `/about`, `/donate`, the published documents (`/conduct`, `/contributing`,
`/security`, `/privacy`, `/brand`), the blog (`/blog`, `/blog/category/:category`, and `/blog/:post`), and the package listing,
search, suggestions, avatars and pages. `/guide` still answers with the documentation index: the guide became the documentation,
and the old address keeps working with the documentation's canonical address. `/health`, `/robots.txt`, `/sitemap.xml` and the
blog's feed, `/blog/feed.xml`, are served as plain responses. The feed is answered with its own media type.

A category or post that does not exist answers the missing page, as any unknown address does. The blog's category route refuses an
empty slug.

Where the request names a reader, the playground's routes receive the peer address as the reader; this router never believes a
forwarded address.

`routes` and `render` take the loaded documentation beside the catalogue. `requestFor` builds a synthetic `GET` for platform rendering
and route tests. `answer` writes the access event and serves the versioned assets through [[website Web Assets]].

Added in the video lessons work: routes for `/lessons` and `/lessons/:lesson` answer the course listing and each lesson, and the sitemap includes the lesson addresses.

## Package pages shared (#367)

The `/@owner` routes are served by [[website Web PackagePages]], which this router serves with the fully loaded snapshot and an identity
`detail` step, so the function renders the same pages.

Resolved Grill Log: one package route list serves both hosts; this module keeps only its own 404 view.

## Mediated pages

`routes`, `render`, and `answer` take the [[website App Static]] application. Every page is a message sent to its mediator — a fixed
`Screen`, search, module, symbol, documentation page, document, blog category, blog post, listing, package search, and suggestions —
and its outcome is answered through [[website Web Answers]]; assets, the sitemap, robots, the feed, health, and avatars are still
read here. `answer` writes one [[website Web Access]] event per request. `/packages/page/1` stays the listing's own address only.

Resolved Grill Log: the router translates HTTP to messages and outcomes to HTTP and nothing else.

## Asset and program routes

The asset route of [[website Web Assets]] serves every static asset from one path rule. A view writes the version token of
[[website Service Assets]] in each asset reference; this router replaces the token with the current version before it writes the page,
so every address is immutable and cached for a year. The search program and its index are served from the same asset folder as the
stylesheets and scenes (see [[website AssetBuild]]). `/search` and `/packages/suggest` answer the same markup that the dialog of
[[website View Finder]] writes in the browser.

## Grill Log

- **Q:** Can /docs/:page capture a deeper documentation address? **A:** No; a route matches only a path with its own number of segments.
- **Q:** Are package file parameters trusted as given? **A:** No; they are URL-decoded and admitted only when the snapshot's file listing contains them.
- **Q:** Does `/blog/:post` shadow the feed? **A:** No; the feed route is matched by its own exact address, and the post route answers only a slug the blog holds.

## Referenced by

[[website Site]] · [[website Service Feed]] · [[website View Blog]] · [[website App Static]]
