---
type: module
path: "@root/website/src/Seo.pudu"
fidelity: Active
tags: [website, seo, sitemap, metadata]
aliases: [website Seo]
---
# Website Seo

Builds route-specific title, description, canonical, robots, Open Graph, Twitter, and JSON-LD head nodes. It also renders
the root robots policy and an XML sitemap from the generated catalogue, the documentation, the blog, and the public package
snapshot.

The home page carries a JSON-LD `@graph` of a `WebSite` (named `Pudu`, with the alternate names search results may show
and a `SearchAction` into `/search?q=`) and the `Organization` behind it, with the 512-pixel mark as its logo and the
repository as `sameAs`. That is what lets a result show the site as "Pudu" and with its logo rather than its domain.
The about page carries `AboutPage` data for Pudu and its author; the author's profile identities are the same fixed
destinations shown to readers.

Each post carries a `BlogPosting` (`postSchema`): its headline, summary, canonical address, publication date as the
header wrote it, its category's label as the article section, and the site as both author and publisher.

The standing paths include `/multiplatform`, the page describing Pudu across platforms, `/community`, and `/blog` with one
path for each of its four categories. They are listed in the sitemap and prerendered with the other fixed pages.

Search pages are `noindex,follow`; canonical content pages are `index,follow`. The sitemap contains only unique canonical
home, documentation index and page, blog front, category and post, about, donation, module-index, module, and symbol-family
URLs. `paths` takes the loaded [[website Service Docs]] and [[website Service Blog]] beside the catalogue, so the prerender
renders every documentation page and every post the sitemap names. The old `/guide` address still answers but is not
listed, because its canonical address is `/docs`. The blog's feed is a file, not a page, so the sitemap leaves it out.

Package paths include the catalog and its numbered pages, handle profiles and their numbered pages, project tabs, numbered
ticket and contribution lists and their details. The files of a release have pages and no sitemap entry. The same path list
drives prerendering, and each discussion detail is its own canonical page. Symbol paths include the
declaration kind to remain distinct on case-insensitive filesystems. It uses absolute UTF-8 URLs and stays one file while the
catalogue remains below 50,000 URLs.

Added in the video lessons work: the head takes an image for link previews, which a lesson sets to its poster when the site has a media address. `lessonSchema` describes a lesson as a video object with its chapters as clips and its transcript as text, and `courseSchema` lists the course as an item list. The sitemap and the path list include the lesson pages.

## Grill Log

- **Q:** Add every search query to the sitemap? **A:** No. _Rationale:_ query combinations create duplicate thin pages and
  unbounded crawl space. _Rejected:_ indexing internal search results.
- **Q:** Block search in robots.txt as well as using `noindex`? **A:** Yes, with package files (`UNCRAWLED`). _Rationale:_ each
  fetch starts the function, and crawlers reading thousands of file pages used most of what the host allows. A blocked address
  can still be listed by its link alone, which costs nothing. _Superseded:_ leaving search open so `noindex` is read.
- **Q:** Why are package files not in the sitemap? **A:** They repeat what the repository already shows, and were a third of it.
- **Q:** Why did search results show a globe for the site? **A:** Its only icon was 64 pixels, and Google shows a favicon only
  at a multiple of 48 pixels, ideally with `/favicon.ico` at the root. _Resolution:_ the icon set in [[website View Layout]].
- **Q:** Add hreflang? **A:** Not until a translated canonical page exists. _Rationale:_ hreflang must identify real alternates,
  not planned translations. _Rejected:_ speculative language tags.
- **Q:** Give each post its own structured data? **A:** Yes. A post is an article with a date and an author, and `BlogPosting`
  states those facts for a search engine without a second source.

Resolved Grill Log: metadata describes visible content, canonical URLs agree with the sitemap, and generated records, not request
text, define indexable API pages.

## Referenced by

[[src/website/_MOC|Website source]] · [[website View Blog]] · [[website Prerender]]
