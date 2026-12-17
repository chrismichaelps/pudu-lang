---
type: module
path: "@root/examples/raylib/Window.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "Foreign Interface"
grammar: "[[grammar/pudu]]"
tags: [module, example, raylib, foreign]
aliases: [Raylib Window]
---

# Raylib Window

## Purpose and interface

Example of a foreign binding to the raylib windowing library. A `foreign "raylib" version "6"` block declares
ten raylib functions with their symbol names, including `InitWindow`, `BeginDrawing`, `DrawText` and
`DrawRectangle`. `Color` is an ordinary record of four `UInt8` fields that crosses the boundary by value.
`runFor(frames)` opens a 480 by 270 window, draws a fixed scene for the given number of frames or until the
window is closed, and returns the frame count. `main` draws 180 frames and prints the count. The example needs a
display and is not a gate. The headless integration fixture is the CI check.

## Grill Log

- **Q:** Why is the foreign call wrapped in one `unsafe(foreign)` region? **A:** The signatures are asserted and
  cannot be checked against the library. The unsafe region is placed once, in the function that makes the
  assertion, so the drawing code does not repeat it.
- **Q:** Why is this example not a test? **A:** Opening a window needs a display, and a check that cannot run on
  every machine is not one the repository can rely on.

## Referenced by

examples/README · [[Snake]]
