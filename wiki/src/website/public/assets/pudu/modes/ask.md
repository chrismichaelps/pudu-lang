---
type: module
path: "@root/website/public/assets/pudu/modes/ask.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, pudu, modes]
aliases: [Pudu Ask Mode]
---

# Pudu Ask Mode

## Purpose and interface

- `ask(pudu, target)`: runs the donation page's pudu. `target` is the support link, or `null` when there is none.

The pudu rises with its ears drooped, head tilted, and eyes wide, then repeatedly makes an asking nod or, when a target exists, glances toward it.
When the target is entered or focused, the pudu perks up, shows a heart, and hops; leaving or blurring the target returns it to pleading.
Clicking the target shows a heart.

## Algorithm

Gestures are chosen at random each cycle, and no gesture runs while the pudu is cheering. Listeners on the target are added once at start.
The pudu waits in a hidden pose and blinks on its own clock, then rises before pleading.

## Negative Logic (Prohibited Paths)

- No gesture starts while the cheering state is set; the state is cleared only after the relaxing moves finish.
- The pudu does not move while the page is hidden; each gesture waits for the pudu to be visible.

## Grill Log

- **Q:** Why does the cheer set a flag before its moves? **A:** A pointer that enters and leaves quickly must not start a second cheer over the first;
  the flag makes the repeat a no-op until the settle finishes.
- **Q:** Why is the blink slowed here? **A:** The blink is started with a slowdown factor of 1.4, which lengthens the interval between blinks; the page passes the factor, so the donation pudu blinks less often than the default.

## Referenced by

website/public/assets/pudu/modes/blinking · website/public/assets/pudu/art/drawing
