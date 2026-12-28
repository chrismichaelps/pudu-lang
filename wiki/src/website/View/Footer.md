---
type: module
path: "@root/website/src/View/Footer.pudu"
fidelity: Active
tags: [website, view, layout]
aliases: [website View Footer]
---
# Website View Footer

The footer of every page. It holds a row of project channel icons from [[website View Channels]], a list of site links, and the base
line: the logo, the author credit, the licence line and the copyright line.

The site links name the community page and the blog, and the blog's own address sits beside the community's in the list.

The footer is prebuilt once while the site compiles, and the same markup is written to every page. It takes no arguments and holds
no script.

External destinations are fixed constants, shown in full in the text, and never taken from request data.

Added in the video lessons work: the footer links to the video lessons at `/lessons`.

## Interface

| Item | Purpose |
| --- | --- |
| `footer` | the footer, prebuilt, for every page |

## Invariants

- The copyright line appears on every page.
- Every external link is a constant of this module or of the channels module.
- The footer holds no script.

## Grill Log

- **Q:** Build the footer from request data? **A:** No. _Rationale:_ its links are fixed, so a prebuilt footer cannot carry a request value into the page. _Rejected:_ a footer that reads the request path.
- **Q:** Show the project channels in the footer? **A:** Yes, as icons. _Rationale:_ a reader who finishes a page finds the repository, discussions and issues there. _Rejected:_ the channels only on the community page.

Resolved Grill Log: the footer is a prebuilt, constant section with the channel icons, the site links and the licence and copyright lines.

## Referenced by

[[website View Layout]] · [[website View Masthead]] · [[website View Channels]] · [[website View Blog]]
