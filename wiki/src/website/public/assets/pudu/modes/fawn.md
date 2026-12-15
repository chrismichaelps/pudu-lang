---
type: module
path: "@root/website/public/assets/pudu/modes/fawn.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, pudu, modes]
aliases: [Pudu Fawn Mode]
---

# Pudu Fawn Mode

## Purpose and interface

- `fawn(pudu)`: runs one of the small pudus that roam beside the large one on the home banner.

Each small pudu keeps its own clock. It appears either fully or by peeking with its eyes, then performs a few beats: glancing at its nearest
companion, looking about, tilting, flicking an ear, sniffing, or hopping. It then ducks out of sight and changes spot only while hidden.

## Algorithm

Beats are chosen at random and never repeat the one just before. The count of beats per appearance is drawn from a range. Holds between
looks are drawn from a range too.

## Negative Logic (Prohibited Paths)

- The spot changes only while the pudu is hidden, so a pudu never jumps in view.
- No beat repeats the previous beat.

## Grill Log

- **Q:** Why does the spot change only while hidden? **A:** A pudu that jumps while visible would read as a glitch rather than a move.
- **Q:** Why avoid repeating a beat? **A:** Two identical glances in a row look like a stuck animation.

## Referenced by

website/public/assets/pudu/modes/roam · website/public/assets/pudu/config/constants
