---
type: module
path: "@root/website/src/View/Home/Try.pudu"
fidelity: Active
tags: [website, view, home, playground]
aliases: [website View Home Try]
---
# Website View Home Try

The program panel of the home page. It holds a row of tabs, one for each offered example, and an editable
program with the example's source. The first tab is current. The panel is a form with three parts: the
tabs, the program and an output region.

The action row has two controls. Open in Playground submits the program with a GET to the shared playground
path. Run posts the program to the page's run action, and the script sends it to the run API. The run
output is written under the program. The output region stays hidden while it is empty.

The section writes the program and its documented output on the server, so the page shows real text
without script. Script adds the Run control's behaviour and the in-place output; without it the form
posts to the playground.

## Interface

| Item | Purpose |
| --- | --- |
| `section` | the program panel for a list of examples, with the tabs and the form |

## Invariants

- The offered examples are `hello`, `shapes`, `errors` and `concurrency`, in that order.
- The first tab is the one the program shows at first paint.
- The form's run control posts to the playground page; the run API path is read by the script.

## Grill Log

- **Q:** Run the examples on page load? **A:** No. _Rationale:_ each run is a request to the run API;
  the page should spend none until the reader asks. _Rejected:_ automatic runs.
- **Q:** Show an empty box until script runs? **A:** No. _Rationale:_ the example source is known at
  build time, so the panel is complete without script. _Rejected:_ a blank program region.

Resolved Grill Log: the panel is prerendered with its example source, and it runs a program only when the
reader asks, through the playground run API.

## Referenced by

[[website View Home]] · [[website Service Playground]] · [[website Web Playground]]
