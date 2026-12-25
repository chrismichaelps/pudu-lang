---
type: module
path: "@root/website/src/View/LibraryNav.pudu"
fidelity: Active
tags: [website, view, reference, navigation]
aliases: [website View LibraryNav]
---
# Website View LibraryNav

The navigation of the standard library reference. Two parts serve every library page.

The library bar is the banner bar of the reference pages. It holds the library's name, which links to the
module map, the language version, and a search link that opens the declaration search of
[[website View Finder]].

The tree is the list beside the page. It is an ordered list of the library's sections. The section being
read is open: under it are its modules, and under the module being read are its declarations. A module row
links to the module's page. A declaration row carries a letter mark from [[website Domain Declaration]] for
its kind, and links to its address.

`Place` records what the reader has open: a module and a declaration, either of them empty above that level.
The current row carries `aria-current`, so the tree and the page agree about the place.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Place` | record | the module and declaration being read |
| `TOP` | const | the place above every module |
| `bar` | function | the library bar over a reference page |
| `sidebar` | function | the tree, opened at the place |
| `kindMark` | function | the letter mark of a declaration |

## Invariants

- At most one row carries `aria-current`.
- The letter marks are hidden from assistive technology; each link names the declaration.
- The tree is built from the catalogue, so it lists only modules the catalogue holds.
- A declaration row appears once per address, so entries that share an address share one row.

## Grill Log

- **Q:** Show every module open at once? **A:** No. _Rationale:_ only the branch being read is open, so
  the tree stays short for a library of this size. _Rejected:_ a fully expanded tree.
- **Q:** List an overloaded name once per entry? **A:** No, once per address. _Rationale:_ declarations that
  share an address share a page, so the tree repeats no link. _Rejected:_ one row per entry.

Resolved Grill Log: a library bar and an opened tree show the place being read, with one row per address and
a letter mark for each kind.

## Referenced by

[[website View Documentation]] · [[website View Dynamic]] · [[website View Finder]] · [[website Domain Declaration]] · [[website Service Catalog]] · [[website public assets docs tree]] · [[src/website/_MOC|Website source]]
