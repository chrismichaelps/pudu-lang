---
type: module
path: "@root/test/Pudu/ProgramImageSpec.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, cache, incremental]
aliases: [Program Image Spec]
---

# Program Image Spec

## Purpose and interface

`programImageProperties` tests the program image of [[Compiler Image]]: a program that starts
again from its image, the changes that make an image stop standing, the diagnostic and
edit-during-compile refusals, strategy-derived programs keeping an image each, and a bundle
starting from its own image.

## Algorithm and edge cases

Compile a program once through a product cache, start it again, and check that the second start
answers the same program from the image without compiling its modules. Then make each change in
turn and check that the program compiles again: an edited module, a module placed earlier in the
search than the one the image was made of, an edited project file, and a product that is no longer
stored: every stored product is removed and the images are left in place. A program with a diagnostic leaves no image. Two programs that derive with one strategy
keep an image each, so one does not replace the other. A bundle's image starts the bundle with no
surroundings to compare.

## Negative logic

No timing thresholds and no reliance on file modification times. Each change is made to a fixture
copied into its own directory, and the expected result is the same program as a cold compile.
Diagnostics are compared by their codes and locations, not by rendered text.

## Grill Log

- **Q:** Compare images by the same run that wrote them? **A:** No; each change is applied and the
  program compiled again from the changed text. _Rationale:_ a second start that reads the same
  files proves only that the image was read, not that it stands for the new text. _Rejected:_
  asserting on a cache entry count alone.

- **Q (2026-12-25):** Why remove every stored product rather than one? **A:** The case is that a start
  finds no product to answer from while its image stands, so the start must be judged on the image alone.
  _Rejected:_ removing nothing, which tested no missing product at all.

## Referenced by

[[src/_MOC]] · [[Repository Test Runner]] · [[Pudu Test Cabal Manifest]] · [[Compiler Image]]
