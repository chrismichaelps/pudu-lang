---
type: module
path: "@root/examples/raylib/Snake.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "Foreign Interface"
grammar: "[[grammar/pudu]]"
tags: [module, example, raylib, foreign, game]
aliases: [Raylib Snake]
---

# Raylib Snake

## Purpose and interface

Snake game built on the same raylib binding as `Window.pudu`. The world is a record holding the body (an array
of cells), the heading, the food cell, the score and a live flag. `advance` moves the snake one cell every sixth
frame, grows it when it eats, and ends the game when the head meets the body. Walls wrap. Arrow keys steer, and a
reversal is ignored. Space restarts after a loss. `fill` is the only place that converts cells to pixels, at 24
pixels per cell on a 24 by 18 grid. `play(frames)` runs the loop for a given frame count and returns the best
score. `main` plays 900 frames.

## Grill Log

- **Q:** Why does a reversal count as no instruction? **A:** A snake cannot turn back into its own neck, so the
  file treats that key press as ignored rather than as a death.
- **Q:** Why is the world a record passed frame to frame? **A:** A step takes the world and returns the next
  one, so no field can be left stale between frames.
- **Q:** Why do the walls wrap instead of killing? **A:** Wrapping keeps a run going long enough to watch, which
  is what the example is for.

## Referenced by

examples/README · [[Window]]
