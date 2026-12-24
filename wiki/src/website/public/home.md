---
type: module
path: "@root/website/public/assets/home/try.js"
fidelity: Active
tags: [website, frontend, playground]
aliases: [website public home]
---
# Website Public Home Try Script

The script of the home page's program panel, in `home/try.js`. It does two things. A tab of the panel carries
its example's source in `data-source`; choosing a tab writes that source into the panel's program field. The
panel's form carries the run API address in `data-run`; Run posts the program there and writes the answer into
the output region under the program.

[[website View Home Try]] prerenders the program and the output region on the server, so the script replaces
text and never builds structure.

## Invariants

- The script sends the program text and nothing else; no reader identifier or cookie is read.
- The address of the run API is read from the form, never written into the script.
- The output region's structure is unchanged by the script; only its text is replaced.

## Grill Log

- **Q:** Run every example when the page loads? **A:** No. Runs are on request only, as the section describes.
- **Q:** Replace the program from a tab without a page change? **A:** Yes. _Rationale:_ the tabs are links to
  the playground, so without script a tab still opens the example there. _Rejected:_ a reload per tab.

Resolved Grill Log: the home script swaps the program from a tab and posts the program on request, and writes
the answer into the output region.

## Referenced by

[[website View Home Try]] · [[website Service Playground]] · [[website View Home]] · [[src/website/_MOC|Website source]]
