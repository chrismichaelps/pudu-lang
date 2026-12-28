---
type: module
path: "@root/test/Pudu/Cli/ReplaceSpec.hs"
fidelity: Active
aliases: [Cli Replace Spec]
---

# Cli Replace Spec

## Purpose and interface

Checks [[Cli Replace]]. A replaced file keeps its whole permission set and leaves no copy beside it.
A file that may not be written is refused and keeps its text. A symbolic link stays a link, and the
file it names is replaced. Each check runs in a scratch directory and removes it afterwards.

## Grill Log

- **Q:** Why does the read-only check come before any copy is made? **A:** A rename asks for permission
  on the directory only, so a read-only file would be replaced without the refusal; the file is opened
  for writing first so that the refusal happens before the copy exists.
- **Q:** Why is the link check skipped on Windows? **A:** Creating a link asks for a privilege there that
  a test run lacks, so the check passes without running.

## Dependencies and consumers

[[Cli Replace]] · [[Repository Test Runner]]

## Referenced by

[[src/test/_MOC]] · [[Cli Replace]]
