---
type: module
path: "@root/website/src/Prerender.pudu"
fidelity: Active
tags: [website, pudu, prerender, seo]
aliases: [website Prerender]
---
# Website Prerender

Loads the catalogue, documentation pages, and public package snapshot; calls `Web.render` for every canonical path returned
by `Seo.paths` — documentation pages and blog posts included — then writes each successful response into the Vercel
static output tree. A documentation directory that cannot be read fails the build. It also writes `robots.txt`, `sitemap.xml` and the blog's `feed.xml` without
starting a server or making loopback requests.

Resolved Grill Log: the sitemap path source and prerender path source are identical, and any route
that fails to answer with HTTP 200 makes the build fail instead of publishing an error page.

Added in the video lessons work: the lesson addresses from [[website Service Lessons]] are passed to the path list, so each lesson page is rendered ahead of time.

## Built through Std.Site (#351)

The pages are written by [[Std Site]] `build` rather than a loop of its own: eight at a time, with
the file for each path decided by its response (an HTML response is a directory's `index.html`, so
`/module/Std.Json` is a page; `robots.txt` and `sitemap.xml` are written at their paths), and a file
whose bytes are already current left alone. Measured on 4 cores: 91 s before, 26 s after, with the
3,705 files byte-identical; a rebuild with nothing changed writes none. Refused paths are reported
one per line and fail the build.

## Writes the Build Output routing (#357)

The prerender is given the Build Output directory and builds with the `Vercel` target: pages under
`static/`, and `config.json` from [[Std Site]] — the `/guide` redirect, cache policies for asset
families, the playground, API, package-search, shared-program, and search routes sent to the
`dynamic` function, then files, `/`, pages by directory, and the function for the rest.

## Package listing through the function (#367)

`/packages` and `/packages/page/*` are sent to the function before files, so the listing includes
packages published since the build ([[website Web Dynamic]]). A new package's own pages have no
static file and reach the function as the fallback. Known package pages, files, and docs stay static.

Resolved Grill Log: `Std.Site` patterns are a path with at most a trailing `*`, so project overview
pages cannot be routed generically without also sending their source and docs tabs, which need the
full snapshot the function does not carry; they remain static until the next build.

## Package pages answered by the function

`/@*` is sent to the function with the listing, and `answeredLive` removes `/@…`, `/packages`, and
`/packages/page/…` from the written pages; the sitemap still lists them. `Std.Site` already accepts
`/@*`: a trailing `*` is a plain prefix and `@` is literal in the generated pattern.

Resolved Grill Log: the snapshot stays the data baseline the function reads; a written package page
would be a stale copy no route sends a reader to, so none is written.

Renders through [[website App Static]], assembled once with the batch loggers of
[[website App Logging]]: warnings and worse unless `PUDU_SITE_LOG_LEVEL` is set.

## Static pages ahead of time

The pages, the routing table, the asset folder, and the search program are all produced before deployment.
The prerender writes the crawlable pages, then [[website AssetBuild]] writes the versioned asset folder,
so the function never renders a page that the static output already holds. The function answers search and
suggestions with the same ranking that the browser program runs over the same compact index
([[website Browser]]). Static pages, the function, and the in-browser program therefore share one ranking
and one view.

## Blog posts and the feed

The paths of every post come from `Seo.paths`, so the prerender renders each post, each blog category, and the blog front. The feed, `/blog/feed.xml`, is added to the fixed files after the sitemap, which leaves it out, so the static output holds the feed beside the sitemap.

## Grill Log

- **Q:** What happens when a route does not answer with HTTP 200? **A:** The build fails instead of publishing an error page.
- **Q:** Why is the file write delegated to the standard site builder? **A:** It writes eight pages at a time and leaves a file whose bytes are already current untouched, so a rebuild with no changes writes nothing.

## Unknown addresses

`rules(assetVersion)` lists the host's rules. Every address the function answers is named there, and
`NotFound{pattern: "/*"}` closes the list, so any other address gets the written `/404` page and starts
nothing. The missing page names no address, since one file answers them all.

- **Q:** How is a new function route kept from being closed by accident? **A:** [[website live pages suite]]
  checks each address the function answers against `rules`.

## Referenced by

[[website Site]]
