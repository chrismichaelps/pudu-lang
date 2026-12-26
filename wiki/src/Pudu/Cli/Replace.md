---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Replace.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, replace]
aliases: [Cli Replace]
---

# Cli Replace

## Purpose and interface

`replaceFile` writes a finished copy of a file beside that file, gives the copy the file's whole
permission set, and renames it into place. A reader sees either the old text or the new text, never a
part of either. An interruption before the rename removes the copy.

- A symbolic link stays a link. The path is resolved first, so the file the link names is the one
  replaced.
- A file that may not be written is refused before a copy is made.
- Other hard links to the file keep the old text, because the rename replaces only the directory entry
  that names the file.

`pudu lint --fix` and `pudu fmt` both persist their output through `replaceFile`.

## Grill Log

- **Q:** Why write the copy beside the file and not in a temporary directory? **A:** A rename is
  whole only within one filesystem, and a temporary directory can sit on another one.
- **Q:** Why open the file for writing first? **A:** A rename asks for permission on the directory
  only, so a read-only file would otherwise be replaced.

## Dependencies and consumers

[[Pudu CLI Lint]] · [[Pudu CLI]]

## Referenced by

[[Pudu CLI Lint]] · [[Pudu CLI]] · [[Cli Replace Spec]]
