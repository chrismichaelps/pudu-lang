---
type: module
path: "@root/test-fixtures/stdlib/UsesArchiveTar.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, archive, tar]
aliases: [Uses Archive Tar]
grammar: "[[grammar/pudu]]"
---

# Uses Archive Tar

## Purpose and interface

Executable fixture for `Std.Archive.Tar`. It checks that an archive is a whole number of 512-byte blocks and ends with the two empty blocks, that a written entry reads back with its path and size, that several entries keep their order and each extracts its own content, that a missing name extracts nothing, that a directory entry keeps its trailing separator, that short data is padded and not truncated, that data crossing a block boundary survives whole, that a truncated header is refused, and that a path longer than the name field reads back through the prefix.

## Grill Log

- **Q:** Why does a directory entry keep its trailing separator in the path? **A:** The check at test 10 expects `logs/`, and the file comment says a directory entry carries no data and keeps the separator. Reading the entry back returns the path as it was written.

## Referenced by

[[00-INDEX]]
