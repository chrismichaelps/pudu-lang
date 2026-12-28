---
type: module
path: "@root/website/public/assets/playground/features/splitter.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features]
aliases: [Playground Splitter]
---

# Playground Splitter

## Purpose and interface

- `bindSplitter({ panes, onResize })`: makes the handle in the `.playground-panes` container a separator with role
  `separator`, a horizontal orientation, a label, and value bounds. It is dragged with the pointer or moved with the up and
  down arrow keys. The output's height is remembered in the browser.

The output's height is a percentage held in the panes' `--output` custom property. It is clamped to `SPLIT.min` through
`SPLIT.max`; `SPLIT.fallback` is used when nothing valid is stored. Each change calls `onResize`.

## Algorithm

Pointer-down captures the pointer and adds the `is-resizing` class to the document element. Pointer-move sets the height from
the pointer's position within the panes, without writing storage. Pointer-up or cancel releases the capture, removes the class,
and writes the current value to `SPLIT.storageKey`. An arrow key moves the value by `SPLIT.step` and writes storage at once.
The stored value is read when the splitter is bound.

## Negative Logic (Prohibited Paths)

- The split is never set outside the minimum and maximum, whether by drag or key.
- A drag does not write storage until it ends.

## Grill Log

- **Q:** Why write storage only at the end of a drag? **A:** A drag produces many pointer movements; writing each one would
  do work that the final value replaces.
- **Q:** Why are the bounds 15 and 80 percent? **A:** They keep the output usable at its smallest and leave the editor the
  rest; see the split constants.

## Referenced by

website/public/assets/playground/config/constants · website/public/assets/playground/dom/nodes
