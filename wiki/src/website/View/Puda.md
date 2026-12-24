---
type: module
path: "@root/website/src/View/Puda.pudu"
fidelity: Active
tags: [website, view, puda]
aliases: [website View Puda]
---
# Website View Puda

The PUDA panel: a dark block that introduces PUDA, the machine learning library written in Pudu. `panel` returns it.

The panel holds the PUDA mark and the name, with the category "Foundation", a heading, and a lead sentence about
tensors, training and inference. It has two actions: "Meet PUDA", which goes to the post at `/blog/meet-puda`, and
"View the source", which opens the library's repository in a new context with `noopener`. The drawing behind the
panel is the `art/puda.svg` of [[website Art Puda]], laid by the `puda` layer of the stylesheets.

The home page and the community page both call `panel`, so the two show the same text and the same actions.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `STORY_PATH` | const | the address of the post that introduces PUDA |
| `panel` | function | the PUDA panel |

## Invariants

- The post link and the repository link are the only links in the panel.
- The panel takes no argument, so it cannot carry a request value.

## Grill Log

- **Q:** Make PUDA a page of its own? **A:** No. The post at `/blog/meet-puda` tells the story, and the panel only points to it.
- **Q:** Build the panel once and share it? **A:** Yes. The home page and the community page show the same panel, so one function holds its text and its actions.

Resolved Grill Log: one panel introduces PUDA in both places it appears, and its only links lead to the story and the source.

## Referenced by

[[website View Home]] · [[website View Community]] · [[website Art Puda]] · [[src/website/_MOC|Website source]]
