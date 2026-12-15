---
type: module
path: "@root/website/public/assets/pudu/modes/shy.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, pudu, modes]
aliases: [Pudu Shy Mode]
---

# Pudu Shy Mode

## Purpose and interface

- `shy(pudu)`: runs the lost pudu on the missing-page view. It peeks with its eyes before rising, follows the pointer with its face, and when the
  pointer or a tap comes close it startles, ducks, and reappears at the far end of the edge. Left alone, it searches.

## Algorithm

Pointer and tap events are read from the window. The pudu emerges only once the pointer has been away from it for a calm period. A pointer
within the startle radius triggers a startle; a pointer further away but on the page moves the face toward it. After a long idle period the pudu
searches: it looks left, then right, sniffs, and looks ahead again.

## Negative Logic (Prohibited Paths)

- The pudu never reappears under the pointer; a startle places it at the spot farthest from the pointer.
- A startle does not run while the pudu is already hiding.

## Grill Log

- **Q:** Why does the pudu emerge only after a calm period? **A:** A pudu that rises while the pointer is near would startle at once, which
  reads as a trap rather than a lost animal.
- **Q:** Why two radii? **A:** The startle radius is the point at which it ducks; the calm radius is the wider area the reader must leave before
  it dares to come up.

## Referenced by

website/public/assets/pudu/modes/blinking · website/public/assets/pudu/config/constants
