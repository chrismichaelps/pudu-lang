---
type: module
path: "@root/website/public/assets/pudu/modes/blinking.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, pudu, modes]
aliases: [Pudu Blinking]
---

# Pudu Blinking

## Purpose and interface

- `blinking(pudu, slow)`: blinks the pudu on its own clock until the page ends. `slow` scales the interval; the default is one.

## Algorithm

Each cycle waits a random interval within the blink range, scaled by `slow`, then waits until the pudu is visible, blinks, and with a fixed
chance blinks again after a short pause.

## Negative Logic (Prohibited Paths)

- A blink never runs while the pudu is hidden; the wait for visibility comes first.

## Grill Log

- **Q:** Why a separate loop for blinking? **A:** Blinking runs whatever else the pudu is doing, so it keeps its own clock rather than being one beat
  of every mode.
- **Q:** Why a chance of a second blink? **A:** A double blink reads as natural; a single blink on every cycle reads as a timer.

## Referenced by

website/public/assets/pudu/config/constants · website/public/assets/pudu/modes/ask
