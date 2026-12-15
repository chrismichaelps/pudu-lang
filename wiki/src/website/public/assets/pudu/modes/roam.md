---
type: module
path: "@root/website/public/assets/pudu/modes/roam.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, pudu, modes]
aliases: [Pudu Roam Mode]
---

# Pudu Roam Mode

## Purpose and interface

- `roam(pudu)`: runs the large pudu on the home banner. It turns up at a spot along the edge, looks about, now and then glances at a nearby
  small pudu, and ducks out of sight. It moves to its next spot only while hidden.

Entrances are chosen at random: a plain rise, a rise with a look left and right, or a rise that ends in an exclamation. A double take (a sink,
a short wait, a rise with an exclamation and a flick) happens with a fixed chance after the beats.

## Algorithm

The first spot is placed only when no companion has been placed. Beats are chosen at random without repeating the last one. The companion glance
looks toward the nearest small pudu when one exists.

## Negative Logic (Prohibited Paths)

- The large pudu does not change spot while visible.
- No beat repeats the one before it.

## Grill Log

- **Q:** Why a double take with a fixed chance? **A:** The reaction is an occasional surprise; a fixed chance keeps it rare enough to notice.
- **Q:** Why is the first spot placed only when no companion exists? **A:** A companion already placed on the edge fixes the layout; placing the
  large pudu over it would overlap the two.

## Referenced by

website/public/assets/pudu/modes/fawn · website/public/assets/pudu/modes/blinking
