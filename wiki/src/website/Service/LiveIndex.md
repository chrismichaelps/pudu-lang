---
type: module
path: "@root/website/src/Service/LiveIndex.pudu"
fidelity: Active
tags: [website, packages, github]
aliases: [website Service LiveIndex]
---
# Website Service LiveIndex

Reads GitHub's `topic:pudu-package` search, most recently updated first, a hundred to a page and at
most ten pages (GitHub's own ceiling). `search` answers the repositories and whether the listing is
**complete**: no page was marked incomplete and the distinct repositories read reach the total GitHub
stated. Only a complete listing lets [[website Service LivePackages]] conclude that a package absent
from it has left the topic; a listing cut short concludes nothing. `None` when the first page is unknown.

`OWNER_KINDS` maps GitHub's account type to `user` or `organization`, the same words the package
build writes. An account of any other type, or of no type, is a person's and reads as `user`.

Resolved Grill Log: completeness is proven from GitHub's own counts rather than assumed from a page
count, because a repository updated while the pages are read moves between pages and would otherwise
look removed. _Rejected:_ hiding a package on any search that omits it.

## Grill Log

- **Q:** How is a listing known to be complete? **A:** From GitHub's own counts: no page is marked incomplete and the distinct repositories read reach the stated total, not from an assumed page count.
- **Q:** Does an incomplete listing remove packages? **A:** No; only a complete listing lets a package absent from it be treated as having left the topic.

## Referenced by

[[website Service LivePackages]] · website/_MOC
