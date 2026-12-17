---
type: module
path: "@root/test-fixtures/stdlib/UsesUiGridAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, ui, grid, layout]
aliases: [Uses Ui Grid All]
---

# Uses Ui Grid All

## Purpose and interface

Executable fixture for [[Std Ui Grid]] placement inside [[Std Ui Layout]]. Its `main` returns the
number of held assertions.

Five named 20-pixel-tall cells are placed in a three-column grid with 10 pixels of gap inside a
320 by 200 canvas. The fixture checks the frames of cells `a`, `c`, `d`, and `e`, where the second row
starts at y 30 and lines up with the first row's columns. It also checks the row count for item counts
and column counts, the cell position for an index, and the number of columns that fit a width given a
cell width and gap. A zero cell width yields one column.

## Grill Log

- **Q:** What does a missing node report as its frame? **A:** A rectangle of negative ones. No real
  placement has that frame, so a missing cell makes the comparison fail instead of aborting the run.
- **Q:** Why is a zero-item grid checked to have zero rows? **A:** An empty list must not reserve a
  row. The fixture asserts zero rows alongside the two-row case for six items.

## Referenced by

[[Std Ui]] · [[Std Ui Grid]]
