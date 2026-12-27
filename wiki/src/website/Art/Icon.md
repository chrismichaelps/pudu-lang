---
type: module
path: "@root/website/src/Art/Icon.pudu"
fidelity: Active
tags: [website, art, icon]
aliases: [website Art Icon]
---
# Website Art Icon

The site's line icons. Each icon is a set of strokes on a 24 unit grid, drawn with `currentColor`, so it takes the colour of
the text around it. All icons share one stroke width and round line caps and joins.

The kinds are `Search`, `Menu`, `Expand`, `Close`, `Code`, `Link`, `Settings`, `Run`, `Phone`, `Handset`, `Browser`, `Laptop`,
`Server`, `Social`, `Repository`, `Discussion`, `Issue`, `Post` and `Feed`. `Expand` is a chevron for an entry with a menu.
`Close` is a cross for dialogs. `Link` is a chain for copying a link. `Settings` is two sliders. `Phone`, `Handset`, `Browser`,
`Laptop` and `Server` mark the platforms and the places a program runs. `Social` is the mark of the project's social account.
`Post` is a page with a folded corner, for the blog. `Feed` is the signal mark of an RSS feed. `Code`, `Run` and the three
project kinds mark the playground and the channels.

`icon` returns the markup of a kind from a const map built once. Each icon is marked `aria-hidden`, since the text beside it
names the action.

Added in the video lessons work: five icons for the lesson player, `Pause`, `Sound`, `Muted`, `Enlarge` and `Shrink`, which the player swaps between as its state changes. See [[website View Lessons Player]].

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `IconKind` | closed kind | the nineteen icon kinds listed above |
| `icon` | function | the inline SVG markup of a kind |

## Invariants

- Strokes are constant path data on one grid; no icon is a raster.
- An icon carries no label of its own and is hidden from assistive technology.
- Every icon uses the same stroke width and line caps.

## Grill Log

- **Q:** Give each icon a text label? **A:** No. _Rationale:_ every use sits beside a visible word, so a label would be read twice. _Rejected:_ `title` elements on the icons.
- **Q:** Add icons for the platforms? **A:** Yes. _Rationale:_ the multiplatform page names each target beside its icon, so a reader scans the targets as pictures first. _Rejected:_ text-only target names.
- **Q:** Add a close icon to dialogs? **A:** Yes. _Rationale:_ the dialogs need a visible close control that reads the same on every page. _Rejected:_ a text-only close button.
- **Q:** Add icons for the blog and its feed? **A:** Yes. The follow block and the channel row name the blog and the feed beside their icons, as the other channels are named.

Resolved Grill Log: the icons are constant strokes in `currentColor`, hidden from assistive technology, with one stroke weight across the set.

## Referenced by

[[website View Finder]] · [[website View Masthead]] · [[website View Home Try]] · [[website View Channels]] · [[website View Playground]] · [[website View Multiplatform]] · [[website View Blog]] · [[src/website/_MOC|Website source]]
