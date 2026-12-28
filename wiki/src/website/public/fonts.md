---
type: asset
path: "@root/website/public/fonts"
fidelity: Active
tags: [website, public, fonts, licence]
aliases: [website public fonts]
---
# Website public fonts

Holds the licence texts of the fonts the site serves: `OFL-Inter.txt` and `OFL-JetBrainsMono.txt`. The
Open Font License requires the notice to travel with the font files.

The fonts themselves are `website/public/assets/fonts/Inter.woff2` and
`website/public/assets/fonts/JetBrainsMono-Regular.woff2`. The site uses Inter for text and JetBrains
Mono for code. Both are self-hosted, and the page preloads them, so no font is requested from another
host.

## Grill Log

- **Q:** Load the fonts from a font service? **A:** No. _Rationale:_ self-hosting keeps every request on
  the site's own origin and lets the browser start the text before the first paint. _Rejected:_ a remote
  font stylesheet.

Resolved Grill Log: the two fonts are self-hosted under the Open Font License, with their licence texts
beside them.

## Referenced by

[[website public styles]] · [[website View Layout]] · [[src/website/_MOC|Website source]]
