---
type: script
path: "@root/website/public/assets/packages/listing.js"
fidelity: Active
tags: [website, packages, asset]
aliases: [Package listing topics]
---
# Package Listing Topics

Makes the catalogue's topics filter in place. The topics row is the `.package-topics` nav and each topic
is an `a[data-topic]` link. A click on a topic, without a modifier key, fetches the topic's search page,
swaps the children of the `[data-results]` region with the same region from the response, sets the
document title, marks the chosen topic with `aria-current`, and pushes the address into history. Back and
forward re-show the address in history. A request in flight is aborted when a newer topic is chosen, and
the region carries `aria-busy` while it loads.

The swapped region is bound again to [[src/website/public/packages-avatars]] and
[[src/website/public/packages-pagination]], so new rows keep their avatars and next-page loading. A failed
fetch or a response without a listing leaves the browser to open the address normally. Without script, each
topic is an ordinary link to its search page.

See [[architecture/PACKAGES]] · [[website View Packages Catalog]].

## Grill Log

- **Q:** Filter by topic on the client or send the reader to a new page? **A:** Swap the listing in place
  and keep the address in history. _Rationale:_ the reader keeps the finder bar and scroll position, and the
  link still works as a page. _Rejected:_ client-side filtering of the full list, which would need every
  project in the page.
- **Q:** What when a request fails? **A:** Open the address. _Rationale:_ the server renders the same list,
  so the reader gets the result without a broken region.

Resolved Grill Log: a newer topic cancels the older request, so a slow answer cannot replace a later choice.

## Referenced by

[[Website source]] · [[src/website/public/packages-main]]
