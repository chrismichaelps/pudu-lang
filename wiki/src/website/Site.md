---
type: module
path: "@root/website/src/Site.pudu"
fidelity: Active
tags: [website]
aliases: [website Site]
---
# Website Site

The `Site` record is everything the complete site serves, loaded once before the first request: the site URL, the
asset version named in every page's asset addresses, the API catalogue, the public package snapshot, the catalogue's
search index, the documentation chapters, the blog, the published release, the published documents, the playground,
and its gates.

`load` reads the catalogue, packages, releases and release notes, playground examples, the documentation and document
sources, and the blog's post files. It publishes the articles, the chapters, the documents and the posts together,
against the linkable catalogue and examples, so a post's links are checked like every other page's. The blog is then
built from the posts and their published articles by `Blog.among`. The search index is prepared from the catalogue
entries once, here, so a request lowers nothing per entry. Documentation is `Docs.among` the published articles. Any
step that fails returns a `SiteError`; `load` never returns a partial site.

The local server, the one-page renderer, and the prerender all serve this same value, so a page cannot show different
content depending on which of them rendered it.

Resolved Grill Log: one record rather than parameters, so the router's signature does not grow with each feature. A
partial site is refused, so a page never renders from a half-loaded value.

Added in the video lessons work: the site holds `lessons`, read from the lessons directory and checked against the published articles and the recordings document at start-up by [[website Service Lessons]].

## Grill Log

- **Q:** Why is the site passed as one record? **A:** So the router signature does not grow with each feature.
- **Q:** Can loading the site fail? **A:** Yes; `load` returns a `SiteError` rather than a partial site.
- **Q:** Is the search index built per request? **A:** No; `Search.index` runs once in `load`.
- **Q:** Are post links checked? **A:** Yes; posts are published with the chapters and documents, so a broken link in a post fails the same check.

## Referenced by

[[website Edge]] · [[website Service Blog]] · [[website Service Docs]]
