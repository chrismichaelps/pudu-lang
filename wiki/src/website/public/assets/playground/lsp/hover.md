---
type: module
path: "@root/website/public/assets/playground/lsp/hover.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, lsp]
aliases: [Playground Hover]
---

# Playground Hover

## Purpose and interface

- `createHover({ editor, session, problemsAt, blocked })`: returns `pointerMoved`, `pointerLeft`, `showProblemsAt`, `hide`, and
  `visible`.

Shows, when the pointer rests on the text, the problems at that position and the server's description of the name there. The
tip is a floating panel that stays open while the pointer is over it.

## Algorithm

Movement restarts a delay; the tip is asked for only when the pointer rests on the same character for the delay. A name character
triggers a question for its description. Problems are shown first, then the description. The tip is hidden after a grace interval
when the pointer leaves, unless it is over the tip. `showProblemsAt` shows the problems under a line, which is how the next-problem
shortcut explains the problem it moved to.

## Negative Logic (Prohibited Paths)

- No description is asked for a character that is not part of a name.
- The tip is not shown while completion is open, so the two panels never overlap.

## Grill Log

- **Q:** Why a grace interval before hiding? **A:** The pointer crosses the gap between the text and the tip; without the grace the tip
  would vanish before the reader reached it.
- **Q:** Why show problems before the description? **A:** A problem is the reason the reader is looking; the description is the
  background.

## Referenced by

website/public/assets/playground/lsp/assist · website/public/assets/playground/dom/floating
