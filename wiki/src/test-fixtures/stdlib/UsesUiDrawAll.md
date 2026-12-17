---
type: module
path: "@root/test-fixtures/stdlib/UsesUiDrawAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, ui, draw, canvas]
aliases: [Uses Ui Draw All]
---

# Uses Ui Draw All

## Purpose and interface

Executable fixture for [[Std Ui Draw]] on a 12 by 12 [[Std Ui Canvas]]. Its `main` returns the number
of held assertions.

Each stroke is drawn onto a white canvas and then sampled at fixed points. A sample is `1` when its
pixel is the ink color, `0` when it is not, and `?` when the pixel cannot be read. The expected
pattern is a string, so a single coverage error changes the whole result. The fixture covers a
one-pixel and a three-pixel horizontal line, a diagonal, a zero-length stroke drawn as a round dot, a
polyline, and an outline stroked inward. It also covers refusals: a zero stroke width, a polyline or
polygon with too few points, with the reported explanation text checked. A linear gradient is checked
at its start, middle, and end, and a polygon is checked as filled, including a concave notch that
stays empty.

## Grill Log

- **Q:** Why compare sampled pixels as a string of 1s and 0s? **A:** One readable pattern per stroke
  makes an off-by-one coverage difference visible in the failure, where a count of inked pixels would
  hide where the difference lies.
- **Q:** Why is a too-short polygon checked as refused rather than skipped? **A:** Refusal is part of
  the contract. The sample pattern for a refused draw is the word `refused`, so a silent success fails.

## Referenced by

[[Std Ui]] · [[Std Ui Draw]]
