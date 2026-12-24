---
type: module
path: "@root/website/src/View/Multiplatform.pudu"
fidelity: Active
tags: [website, view, multiplatform]
aliases: [website View Multiplatform]
---
# Website Multiplatform View

The page that explains where Pudu runs and what can be shared between the places. It is the first entry of the
Solutions menu and is grouped in [[website View SectionBar]]. It uses the listed page frame of
[[website View Layout]] with the Multiplatform sheet and the footer.

The page has a dark banner and then six sections, in order:

- **Hero.** A title, a lead and a row of the five platforms, each with its icon: Android, iOS, Web, Desktop and Server.
- **Choose what to share.** Three choices: one application written once, logic with native pieces, and logic only.
  Each choice shows its drawing from [[website Art Device]] beside its text and a link to the page that explains it.
- **Choose where to run.** Five choices, one per platform, each with a sentence on what Pudu does there.
- **A whole application.** A short Pudu program that keeps a count and shows it with a button, beside a drawing of
  the same program on a phone. The sample program is checked with the compiler.
- **One command for every platform.** The commands that scaffold, test and start a mobile project.
- **Questions.** Six questions in `details` disclosures, each with a plain answer.

The choices are radio buttons in a group, one group per row. The checked radio shows its panel, so the choices
need no script; the arrow keys move between them. The closing panel is a `panel tiled` container that links the
mobile guide and the download page.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `page` | function | the multiplatform page for a site URL |

## Invariants

- The choices are radio inputs, so the page works without script.
- Each choice's panel is written beside its label; no panel is loaded or fetched.
- The sample program is the one the compiler checks; the page shows it unchanged.
- The mobile modules are described as unstable, with their names subject to change between releases.

## Grill Log

- **Q:** Use tabs with a script for the choices? **A:** No. _Rationale:_ radio buttons give keyboard movement and
  the selected state without script, and every panel is already on the page. _Rejected:_ a script-driven tab set.
- **Q:** Describe the mobile modules as ready for production? **A:** No. _Rationale:_ the modules are marked
  unstable, and a project turns them on in its manifest. _Rejected:_ a stability claim.
- **Q:** Show a sample that the compiler has not checked? **A:** No. _Rationale:_ a reader who copies the sample
  must be able to run it. _Rejected:_ an illustrative sketch.

Resolved Grill Log: one page answers what is shared, where it runs, what a program looks like and what to ask
first, with every choice made by radio input and every sample checked.

## Referenced by

[[website View Masthead]] · [[website View SectionBar]] · [[website Art Device]] · [[website Art Icon]] · [[website View Layout]] · [[website public styles]] · [[src/website/_MOC|Website source]]
