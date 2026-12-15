---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Stat.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, file, metadata]
aliases: [Std Posix Stat]
---

# Std Posix Stat

## Purpose and interface

File metadata and directory creation through POSIX calls.

- `type FileStat = { size, mode, mtime }`.
- `stat(path)`, `fstat(fd)`: read metadata by path or by open descriptor.
- `mkdir(path, mode)`, `chmod(path, mode)`.
- Mode tests: `isRegular(mode)`, `isDir(mode)`, `isSymlink(mode)`, each masking the file-type bits.

## Grill Log

- **Q:** Why are the file-type tests written as masks rather than calls?
  **A:** The file type is a field of the mode word, so each test masks that field and compares it with
  the type code, the same way `S_ISREG` and its companions are defined.

## Referenced by

[[Std Posix]]
