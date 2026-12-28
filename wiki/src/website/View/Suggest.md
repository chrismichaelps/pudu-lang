---
type: module
path: "@root/website/src/View/Suggest.pudu"
fidelity: Active
tags: [website, view, search]
aliases: [website View Suggest]
---
# Website View Suggest

The list of matches for the search dialog of [[website View Finder]]. `matches` ranks the index with the same
ranking as the search page ([[website Service Search]]) and returns at most eight matches. Each match is an
option in a listbox with a stable id, a kind word in its tone colour, a name, its module and its signature.
Each option links to the declaration's address. When nothing matches, the answer is one status line that
names the query.

The list is built where the reader is, so the query leaves the page only through the search link under it,
"See every match", which goes to the search page.

## Interface

| Item | Purpose |
| --- | --- |
| `matches` | the ranked matches for a query, as a listbox, or a status line when none match |

## Invariants

- The list holds at most eight options.
- Each option's text is escaped; a query never reaches the markup unescaped.
- Options link to the canonical declaration address the search page uses, so the first hit is the same on both.
- Each kind is painted with one of four tones; any other keyword uses the first tone.

## Grill Log

- **Q:** Keep a second ranking for suggestions? **A:** No. _Rationale:_ two rankings disagree on the top hit,
  and a reader who sees one answer in the dialog and another on the page loses trust. _Rejected:_ a
  prefix-only suggestion list.
- **Q:** Return JSON to the dialog? **A:** No, markup. _Rationale:_ the dialog writes the markup directly, so
  the escaping rule lives in one place. _Rejected:_ JSON rendered again in the page.

Resolved Grill Log: suggestions and search results come from one ranking and one view, bounded and escaped in
one place.

## Referenced by

[[website View Finder]] · [[website Browser]] · [[website Service Search]] · [[website View Dynamic]]
