---
type: module
path: "@root/website/src/Service/LiveDiscussions.pudu"
fidelity: Active
tags: [website, packages, github]
aliases: [website Service LiveDiscussions]
---
# Website Service LiveDiscussions

A package's Tickets and Contributions tabs as GitHub holds them: the hundred most recently updated
conversations of the talk's listing. A `mixed` talk leaves pull requests out of its listing, and a
talk with `drafts` reads the draft flag. The function compares no kind; it reads the talk's flags, and each item is shaped as the build's `Discussion` record —
title and body clipped as the build clips them, author, state (`merged` for a merged pull request),
dates, comment count, up to twelve labels, and the conversation's GitHub address. Remembered with the
`conversation` freshness (a minute fresh, a day stale). `None` when GitHub cannot answer, and
[[website Service LivePackages]] then keeps the snapshot's conversations.

`pathOf` reads a repository's `owner/name` from its GitHub address and answers empty for any other.

Resolved Grill Log: conversations are read live for every package, known ones included, because they
change by the minute and belong to no release. _Rejected:_ reading them only for packages the build
has not seen, which left known packages' tabs a build behind.

## Grill Log

- **Q:** Are conversations cached as part of the package snapshot? **A:** No; they are read live for every package, including known ones, because they change by the minute and belong to no release.
- **Q:** What happens when GitHub cannot answer? **A:** The result is None and the snapshot's conversations are kept.

## Referenced by

[[website Service LivePackages]] · [[website live pages suite]] · website/_MOC
