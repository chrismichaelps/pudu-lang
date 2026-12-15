---
type: module
path: "@root/website/public/assets/packages/search/client.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, search]
aliases: [Package Suggestion Client]
---

# Package Suggestion Client

## Purpose and interface

- `suggestionClient()`: returns one suggestion reader for one search box, with `fetchSuggestions(query, filter)`
  and `cancel()`.
- `SuggestError`: an error carrying the HTTP status when the suggestion endpoint does not answer successfully.

## Algorithm

Each request first cancels the one before it through an abort controller, and records a generation number. The
generation changes on every request and on cancel. An answer is returned only when its generation is still
current; an answer that arrives after a newer request resolves to `null`, so it never replaces newer results.
An abort error also resolves to `null`. Any other failure is raised to the caller.

## Negative Logic (Prohibited Paths)

- A stale answer is never returned to the caller, even when its fetch succeeded.

## Grill Log

- **Q:** Why are both an abort and a generation check used? **A:** The abort stops the network work when it can;
  the generation check covers the case where the response has already arrived and only the rendering is stale.
- **Q:** Why does the query go in the URL? **A:** It is a public search term, and the endpoint answers the same
  query with the same suggestions for any reader.

## Referenced by

website/public/assets/packages/search/box · website/public/assets/packages/search/constants
