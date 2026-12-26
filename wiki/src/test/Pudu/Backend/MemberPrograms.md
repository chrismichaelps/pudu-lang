---
type: module
path: "@root/test/Pudu/Backend/MemberPrograms.hs"
fidelity: Active
grammar: "[[grammar/pudu]]"
tags: [module, test, backend, corpus]
aliases: [Test Backend Member Programs]
---

# Test Backend Member Programs

## Purpose and interface

Corpus of whole programs for reads of a part of a value: an array's `at`, `first` and `last`, a tuple's `first` and `second`, a function held in a tuple part and called, and a method the program declares under a built-in name. The module exports `memberSuccessPrograms`, a list of labelled programs with their expected output. [[Backend Module Programs]] includes it in the ordinary module corpora, so each program runs on every backend the corpus reaches.

## Coverage

- Items read past both ends of a non-empty array, of an empty array, and of an array of arrays. A record read through an item, `pins[0].spot.second`, is included.
- A part of a tuple that is a function, called as `held.first(4)`, and read as a value as `held.second`.
- A declared method named `length` on an array of integers, `abs` on an integer and `first` on an array of booleans. The program calls each, reads `length` as a value and calls that, and prints the declared answers rather than the built-in ones.

## Two-module programs (#1409)

`memberModulePrograms` has two programs with a module `Sizes` that declares `length` on `Array[Int]` through a trait. When `Main` imports only `size`, the trait is not in scope, so `xs.length()` in `Main` is the built-in length and `n + 1` prints `3`, while `size` in `Sizes` answers `many`. When `Main` also imports `Size`, the trait is in scope and `xs.length()` is the declared `many`. Both expected texts are handwritten, as above.

## Failures and negative logic

The expected outputs are handwritten and do not come from the evaluator or the emitter. A program that changes its answer between backends fails the corpus rather than being rewritten to match.

## Resolved Grill Log

Resolved 2026-12-25, refs #1408, #1409.

- **Q:** Why handwritten outputs? **A:** An expected answer taken from the evaluator would pass a wrong evaluator. The printed text is written out here, so each backend is held to the same stated answer. _Rejected:_ generating the expected text from the interpreter run.
- **Q:** Why print the declared answer rather than assert it? **A:** A printed line shows both the call and the read in one output, so a read that answers the built-in shows as a different line. _Rejected:_ separate assertions per read, which would split one behaviour across several programs.

## Referenced by

[[Backend Module Programs]] · [[Test Eval Member Read]] · [[src/test/_MOC]]
