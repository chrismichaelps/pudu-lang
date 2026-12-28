---
type: module
path: "@root/website/src/View/Finder.pudu"
fidelity: Active
tags: [website, view, search, dialog]
aliases: [website View Finder]
---
# Website View Finder

The search dialog and the search form. `dialog` is a native `dialog` element of class `finder on-dark`, prebuilt
once and included in every page by [[website View Layout]]. It holds a labelled search field with an example
placeholder, a close control, a start list of suggested queries, and an answer region that the list of matches
from [[website View Suggest]] fills.

The dialog hangs under the end of the masthead, at the right edge of the window, so its matches fall beneath the
field. Its close control is the close icon of [[website Art Icon]] with the text "Close" as its label. The dialog
is on the dark ground, so its text and field take the dark-surface colours.

`form` is the search form of the search page. It submits a GET to `/search` with the query in `q`. `suggestions`
is the list of queries worth trying: a name, a shape, a kind. Each links to the search page.

Without script the dialog is never shown, and the masthead's search link goes to `/search`, so search works on
every page. With script, [[website public finder]] opens the dialog on `/`, Cmd+K or Ctrl+K, and runs the query
through [[website Browser]]. The markup is the same in both cases; script adds behaviour and removes nothing.

## Interface

| Item | Purpose |
| --- | --- |
| `dialog` | the search dialog, prebuilt and included in every page |
| `form` | the search form of the search page, prefilled with a query |
| `suggestions` | the list of suggested queries, each linked to the search page |

## Invariants

- The dialog is a native `dialog` element, not a `div` with a role.
- The field is a combobox that controls the answer list, and the answer region is a polite live region.
- A query the reader types is never placed in a URL until the reader submits the search page.
- The suggested queries are fixed in this module.

## Grill Log

- **Q:** Build search as a page-only form? **A:** No; the dialog is reachable from every page. _Rationale:_
  a reader looking for a symbol should not navigate first. The `/search` form keeps the path without script.
  _Rejected:_ a dialog with no fallback.
- **Q:** Use a custom modal? **A:** No. _Rationale:_ the native element supplies the modal behaviour, which
  custom code tends to get wrong. _Rejected:_ a `div` modal with its own focus handling.
- **Q:** Hang the dialog under the masthead rather than centre it? **A:** Yes. _Rationale:_ the matches stay
  next to the field that produced them, under the bar the reader is already using. _Rejected:_ a centred modal.

Resolved Grill Log: the dialog is native markup that works without script through the search page, hangs under
the masthead on the dark ground, and script only opens and fills it.

## Referenced by

[[website View Masthead]] · [[website View Suggest]] · [[website View LibraryNav]] · [[website public finder]] · [[website Browser]] · [[website Art Icon]]
