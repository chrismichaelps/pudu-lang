---
type: module
path: "@root/website/public/assets/pudu/art/drawing.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, pudu, art]
aliases: [Pudu Drawing]
---

# Pudu Drawing

## Purpose and interface

- `draw(actor, front)`: draws the pudu into `actor` and its front hooves into `front`, and returns the parts the moves address: hooves,
  marks, body, head, face, nose, heart, both ears, the eyes, and the wide eyes.

The drawing is an inline vector of a head, body, ears, antlers, muzzle, nose, eyes, cheeks, a mouth, and a heart. Each half of the round
shapes is painted in a darker and a lighter tone, the lighter half clipped to the right of the centre. The front hooves are drawn into a
separate layer above the banner so they can hook over its edge.

## Algorithm

Each drawing gets its own clip identifier, so several pudus on one page do not share an identifier. The body is wrapped in an HTML element
so that the rise and duck run on the compositor; an SVG group would repaint the drawing on every frame.

## Negative Logic (Prohibited Paths)

- No drawing shares a clip identifier with another drawing on the page.
- Moves never transform the SVG group directly; they transform the HTML body.

## Grill Log

- **Q:** Why an HTML wrapper rather than moving the SVG group? **A:** Moving an SVG group repaints the drawing each frame; an HTML transform is
  handled without repainting, which keeps the motion smooth.
- **Q:** Why a separate front layer for the hooves? **A:** The hooves must appear over the banner's edge while the body stays behind it.

## Referenced by

website/public/assets/pudu/modes/ask · website/public/assets/pudu/config/constants
