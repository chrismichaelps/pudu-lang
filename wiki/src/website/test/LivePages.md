---
type: test
path: "@root/website/src/Test/LivePages.pudu"
fidelity: Active
tags: [website, packages, test]
aliases: [website live pages suite]
---
# Website Live Pages Suite

Renders package pages through the function against the stand-in GitHub of [[website live stand]]:
a new package's overview and dated releases, the listing and the owner's profile, an unlisted package
answering a briefly cached 404 that is not indexed, the snapshot served when GitHub is unavailable, a
snapshot release's source and API catalogue, a missing file, and the prerender leaving package pages
to the function. CI runs it with the other website suites.
The live default Source route opens a README even when it is not the tree's first file; the full
package search includes a public declaration from a release added by the live overlay. A release
published without `pudu-api.json` has its Docs tab read from its sources at its commit, while one
whose files cannot be read keeps the note that no reference exists. A directory opens at its README, then its index, then its first file.

Resolved Grill Log: pages are rendered through the same routes the function serves, so the suite
checks what a reader receives, headers included.

## Grill Log

- **Q:** Does a missing package answer as a cached 404? **A:** Yes, with a briefly cached 404 that is not indexed.
- **Q:** What does a release without pudu-api.json use for its Docs tab? **A:** Its reference is read from its sources at the commit, unless the files cannot be read.
- **Q:** Why does a failed preparation answer `-1`? **A:** `pudu test` reads a positive answer as the number of checks that held, so any positive status would report a suite that checked nothing as passing.

## Referenced by

website/_MOC
