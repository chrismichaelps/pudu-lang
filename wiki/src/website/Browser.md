---
type: module
path: "@root/website/browser/Browser.pudu"
fidelity: Active
tags: [website, browser, search, wasm]
aliases: [website Browser]
---
# Website Browser

The program the search dialog runs in the browser. It is written in Pudu, compiled natively to C11, and
then compiled to WebAssembly. Its input is one query line and the compact search index of
[[website Service Catalog]]; its output is the markup of [[website View Suggest]] for that query.

The program reads one query line from the host, reads the index once as a single read-only file, ranks
the entries with the same ranking the server uses, and writes the markup into an output buffer the host
hands to the page. It holds no state between queries: each query runs in a fresh instance, so a reader's
earlier queries cannot influence a later answer.

The host surface it needs is [[website browser runtime]]: a size-class allocator, one read-only file, the
output hand-off, no clock, and no threads. The build of the program and its runtime is
[[website browser build]].

## Interface

| Item | Purpose |
| --- | --- |
| input | one query line, and the compact index file |
| output | the suggestion markup for the query, or an empty answer |
| entry | `main`, which reads one query line and writes the markup |

`main` reads the first line from standard input and returns status `1` when no line is present. It loads
`search-index.txt` through `Catalog.loadSearch`, builds the search index, and writes the rendered
suggestion markup of `Suggest.matches` followed by a line break. Any load failure returns status `1`.

## Invariants

- The ranking is the server's ranking, applied to the same index format; both call `Search.index`
  and the same suggestion view.
- The program never reads the clock, creates a thread, or fetches a second file.

## Grill Log

- **Q:** Run the search in JavaScript in the browser? **A:** No. _Rationale:_ a second ranking in
  JavaScript would disagree with the server on the top hit. The same program compiled to WebAssembly
  keeps one ranking. _Rejected:_ a hand-written client ranking.
- **Q:** Keep state between queries? **A:** No. _Rationale:_ a fresh instance per query means one
  query's memory cannot leak into the next and the runtime needs no reset logic. _Rejected:_ a
  long-lived instance reused across queries.
- **Q:** Read the index in pieces? **A:** No, one read-only file. _Rationale:_ the index is small
  and immutable for a deployment, so one read gives the program a plain buffer to scan.

Resolved Grill Log: the browser program is the server's ranking compiled to WebAssembly, run one
instance per query over one read-only index.

## Referenced by

[[website View Finder]] · [[website View Suggest]] · [[website browser runtime]] · [[website browser build]] · [[architecture/WEBSITE]]
