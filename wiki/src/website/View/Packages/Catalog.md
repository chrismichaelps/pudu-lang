---
type: module
path: "@root/website/src/View/Packages/Catalog.pudu"
fidelity: Active
tags: [website, packages, view]
aliases: [website View Packages Catalog]
---
# Website Package Catalog

Renders `/packages`, the owner profile `/@handle`, and search results. Every listing opens with a
finder: a header naming the library with a switch to the standard library, the shared search box
([[website View Packages Frame]]) in a bar that stays at the top of the window while the list is
read, and a one-line hint.

The catalogue then shows a topics row. Each topic is a link to a search for that keyword, so topics
work without a script and can be shared. The row shows the eight most used topics; the rest sit
behind a "Show more" disclosure. The topic matching the current search is marked as current.

Projects render as a `Grid` list of cards. The list kind comes from a const table keyed by `ListKind`
(`Grid` to `package-list package-grid`, `Wide` to `package-list package-wide`). Each card is tinted by its project name, and
holds the name and stars, the owner's avatar and handle, the description, its keywords, and the
license and latest release. Catalogues with more than six projects first show the six most-starred
projects, then every project in snapshot order. The publish panel comes last. It is a dark `panel tiled on-dark` container, so it shares the ground of the other dark panels. An empty catalogue
shows the three commands that publish a first package instead of the lists.

A search renders the same finder and topics row, then two lists: matching projects as `Wide` rows,
then matching declarations. Each declaration row carries its kind mark, module and name, project and
release, and signature, and links to the package Docs anchor. A `filter` parameter searches inside
one project: it lists that project's declarations only, and the count line names the project.
Search results are server-rendered and not indexed.

Catalogue, handle, and search lists show one bounded page at a time. Numbered URLs (`/packages/page/N`,
`/@handle/page/N`) and the search page parameter, which keeps the filter, serve the same pages without
a script. Declaration matches advance in bounded pages, so a broad search does not hide later results.

See [[architecture/PACKAGES]] · [[website Service Packages]] · [[Package live search]].

## Grill Log

- **Q:** Answer 404 at `/packages` before any package exists? **A:** No; the finder and an empty state with the three commands that publish a package (name it `@owner/repo`, `pudu login`, `pudu release 0.1.0`). _Rationale:_ a reader looking for packages learns how to add the first.
- **Q:** Keep project rows global when a filter is set? **A:** No. _Rationale:_ a filter is chosen from a project row to search inside that project; other projects beside its declarations contradict the choice.
- **Q:** Cards or a ledger for the catalogue? **A:** Cards in `Grid`; search projects as `Wide` rows. _Rationale:_ the catalogue is browsed, so each project gets a tinted card; search results are compared down a column, so each project is one row.
- **Q:** Topics as a side column or a row? **A:** A row of links above the lists. _Rationale:_ a topic is a search, so it reads as a filter bar beside the finder, and a side column leaves the lists narrow.

Resolved Grill Log: query results are not indexed, while canonical catalogue and handle pages are generated from the public snapshot. Topic links search by keyword instead of repeating packages on the catalogue.
The most-starred group is a discovery aid on a larger catalogue; the complete list remains explicit
and deterministically ordered by the snapshot. Declaration order is the search service's ranking,
shared with the suggestion box.
The most-starred group renders from `Packages.featured`, the same selector the home showcase uses,
so both agree on the same snapshot. Live counts converge through the listing script.

## Referenced by

[[src/website/Service/PackageSearch]] · [[Website Package Data States]] · [[Website source]] · [[src/website/public/packages-pagination]]
