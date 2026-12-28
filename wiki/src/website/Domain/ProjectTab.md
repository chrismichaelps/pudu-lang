---
type: module
path: "@root/website/src/Domain/ProjectTab.pudu"
fidelity: Active
tags: [website, domain, packages, tabs]
aliases: [website Domain ProjectTab]
---
# Website Domain ProjectTab

The tabs of a package's page and the conversations a repository holds.

`TabKind` is a closed kind: `Overview`, `Source`, `Docs`, `Releases`, `Tickets` and `Contributions`.
`TABS` is a const table; each tab names the segment after the project's address (empty for the
overview) and the word on its link. `tabOf` returns the tab of a kind.

`TalkKind` is `Issues` or `Pulls`. `TALKS` says which tab lists each kind, the GitHub listing and item
segments, the words that invite a reader to start one, whether the listing is `mixed`, and whether the
kind has `drafts`. A `mixed` listing also holds the other kind: GitHub's issues listing returns pull
requests too, and those are left out. Only the Pulls kind has `drafts`, so its draft state is read.
Issues appear under Tickets, pull requests under Contributions. `talkOf` returns a talk record.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `TabKind` | closed kind | the six tabs of a package page |
| `Tab` | record | segment and label of a tab |
| `TABS` | const | the tabs in page order |
| `TalkKind` | closed kind | `Issues` or `Pulls` |
| `Talk` | record | the tab, segments, invitation, `mixed` and `drafts` flags of a conversation kind |
| `TALKS` | const | one talk record per kind |

## Invariants

- Each kind has one tab and each tab has one segment; the overview segment is empty.
- Every talk points at a tab that exists in `TABS`.

## Grill Log

- **Q:** Build the tab links from the page's own route? **A:** No. _Rationale:_ the segments are fixed
  and the routes read them from this table, so a link and a route cannot disagree. _Rejected:_ string
  joins in each view.

Resolved Grill Log: one const table defines the tabs and the conversation kinds of a package page.

## Referenced by

[[website View Packages Project]] · [[website View Packages Frame]] · [[website Service LivePackages]] · [[website Service LiveDiscussions]] · [[src/website/_MOC|Website source]]
