---
type: module
path: "@root/website/src/View/Home.pudu"
fidelity: Active
tags: [website, view, home]
aliases: [website View Home]
---
# Website View Home

Renders the home page. It is built on the listed page frame of [[website View Layout]] and has two parts.

The dark opening is the page banner, a `div` of class `opening on-dark`. It holds four parts in order:

- **Hero.** The name `Pudu`, the lead "Typed. Checked. Clear.", the latest release with a link to the release notes, and one
  action, Get started, which goes to the start path of [[website View Masthead]].
- **Program.** The runnable panel of [[website View Home Try]]: tabs, the program, Open in Playground and Run.
- **Standard library.** A `panel tiled on-dark` stating the module count from the catalogue, with links to the API map and the
  standard library overview.
- **What is new.** The newest post of each blog category, as cards from [[website View Posts]], followed by a link to the blog. The
  pudu of [[website Art Pudu]] stands over the last of these cards, at its top edge, so the figure looks over the stories below it.
  Its motion is styled by the `pudu` layer of the Home sheet ([[website public styles]]).

The light part is the page content, a `div` of class `home`, with six sections in order: what you can build, the PUDA panel of
[[website View Puda]], a `panel panel-tall tiled on-dark` download panel for the release, the community panel with the logo mark from
[[website Art Mark]], support as a `panel tiled on-dark`, and a closing start action.

Dark containers share the `panel tiled` classes from the common sheet, so they carry one ground. Packages have their own pages, and the
home page shows none. The home page loads one script, `home/try.js`, which runs the program panel in place.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `home` | function | the home page from the site URL, catalogue, release, examples and blog |

## Invariants

- The hero holds one action; the other links sit in the panels below it.
- The module count shown is the catalogue's count, not a value written in the view.
- The news cards are the blog's newest post of each category, so a new post reaches the home page without a view change.
- The page holds no package list, no signature section and no section on where programs run.
- Each dark container is a `tiled` panel, so the containers share one ground.

## Grill Log

- **Q:** Show a list of options in the hero? **A:** No. _Rationale:_ one action keeps the first screen a single decision; the other routes sit in the panels. _Rejected:_ a list of links in the hero.
- **Q:** Show packages on the home page? **A:** No. _Rationale:_ packages have their own pages, so the home page names the library and stops there. _Rejected:_ a featured-packages section.
- **Q:** Draw a figure over the news stories? **A:** Yes. _Rationale:_ a single figure at the edge of the stories gives the section one point of attention, and its motion stops for readers who ask for less motion. _Rejected:_ a figure in the hero, which would add a second action-like element to the first screen.
- **Q:** Show the news as the release and guide cards? **A:** No. The news is the blog's newest post of each category, so the release notes and the guides reach the home page through the posts that announce them.

Resolved Grill Log: the dark opening holds the hero, the program, the library and the news; the light part holds what the language builds, the PUDA panel, the download, the community, support and the start action.

## Referenced by

[[website View Layout]] · [[website View Banner]] · [[website View Home Try]] · [[website Art Motif]] · [[website Art Mark]] · [[website Art Pudu]] · [[website View Multiplatform]] · [[website Web Routes]] · [[website View Puda]] · [[src/website/_MOC|Website source]]
