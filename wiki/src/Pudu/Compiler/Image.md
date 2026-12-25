---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Image.hs"
fidelity: Active
domain: "[[Compiler Pipeline]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, compiler, cache, incremental]
aliases: [Compiler Image]
---

# Compiler Image

## Purpose and interface

Start a program none of whose files changed from the state its last run settled on, without
parsing, elaborating or keying any module. A stored image names the checked products of the program
in link order, so a start that still stands reads the products and nothing else.

Export `startProgram`, `recordBundled` and `startBundled`. `startProgram` returns the program at a
path, from its image when that still stands and otherwise compiled, leaving an image for the next
start. `recordBundled` keeps the image of a program a bundle is made of among its products.
`startBundled` returns the program a bundle carries, whose entry has been written at a path, and
compiles it only when no image stands. Images are kept by [[Compiler Cache]] under the kind verdicts use, keyed by
the image name.

## Algorithm and invariants

An image lists, in link order, every module of the program: the module's name, the digest of its
text, the name of its checked product and the modules that product's spans also point into. The
root is listed last, because modules that import each other are ordered by name among themselves
and the root may be one of them.

The image also holds a digest of the surroundings, which are the project files above the root and
the roots that modules are searched in. It is keyed by the purpose `run`, the path as given and the working directory.

An image stands only when all three hold. Every text found first in the search for each module has
the digest recorded for it. The surroundings are the same. Every product named by the image is
still stored and reads back under its guests. Only then is the program made from the products, and
the root is read at the path named on the command line.

A program with any diagnostic leaves no image. A project file edited between the start of the
compile and its end leaves no image, because the program may have been made from either text.
Otherwise the program is compiled as before and an image is stored for the next start.

A bundle has no surroundings, because it looks nowhere outside itself. Its image is kept under a
key of its own with empty surroundings text, not a digest, and its modules are searched only in the roots of
the isolated resolution context of the bundle's entry.

The products themselves are not held by the image. They are read from [[Compiler Cache]] by name
when the image is restored, and a product that is missing or unreadable makes the whole image a
miss.

## Negative logic and edge cases

A changed text, a module that now resolves to another file, a changed project file above the root
or a missing product is a miss, and the program is compiled as before. A missing or damaged image
is a miss. A program with a diagnostic is never restored from an image, so its diagnostics are
always produced by the compiler that reports them. An image is never stored for a program whose
root could not be read.

- A program restored from its image carries no exports, interfaces or project settings. That is
  enough to run it and nothing else; the editor and the prompt compile instead.

## Grill Log

Resolved 2026-12-25, refs #1349.

- **Q:** Why digests of text and not file times? **A:** A time can stay the same over a change and
  differ over none. A digest of the text is the only thing that decides what the check saw.
  _Rejected:_ modification times.
- **Q:** Why does the image name products and not hold them? **A:** Products are shared between
  programs. Holding them in the image would copy each shared product into every program that uses
  it, and two programs would no longer share one stored entry. _Rejected:_ storing products inside
  the image.
- **Q:** Why guests? **A:** A derived implementation sits in the strategy's module but points into
  the text of the module that asked for it, so that text is needed to place it. A restored product
  that lists its guests can be read against those texts, and the image records them by name for
  that reason. _Rejected:_ recording the strategy's module alone, which cannot place the spans.

## Linkage and referenced by

Requires [[Compiler Cache]], [[Compiler Product]], [[Compiler Program]], [[Compiler Verdict]] and
[[Cache Persist]]. Used by the `run` and bundle start paths of the [[Pudu CLI]] entry point.

[[src/Pudu/Compiler/_MOC]]
