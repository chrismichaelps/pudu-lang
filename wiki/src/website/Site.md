---
type: module
path: "@root/website/src/Site.pudu"
fidelity: Active
tags: [website]
aliases: [website Site]
---
# Website Site

The `Site` record is everything the complete site serves, loaded once before the first request:
the site URL, the asset version named in every page's asset addresses, the API catalogue, the public
package snapshot, the catalogue's search index, the documentation chapters, the published release,
the published documents, the playground, and its gates.

`load` reads the catalogue, packages, releases and release notes, playground examples, and the
documentation and document sources, then publishes the articles against the linkable catalogue and
examples. The search index is prepared from the catalogue entries once, here, so a request lowers
nothing per entry. Documentation is `Docs.among` the published articles. Any step that fails returns a
`SiteError`; `load` never returns a partial site.

The local server, the one-page renderer, and the prerender all serve this same value, so a page cannot
show different content depending on which of them rendered it.

Resolved Grill Log: one record rather than parameters, so the router's signature does not grow with
each feature. A partial site is refused, so a page never renders from a half-loaded value.

## Grill Log

- **Q:** Why is the site passed as one record? **A:** So the router signature does not grow with each feature.
- **Q:** Can loading the site fail? **A:** Yes; `load` returns a `SiteError` rather than a partial site.
- **Q:** Is the search index built per request? **A:** No; `Search.index` runs once in `load`.

## Referenced by

[[website Edge]]
