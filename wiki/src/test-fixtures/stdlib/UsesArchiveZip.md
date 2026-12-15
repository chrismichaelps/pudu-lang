---
type: module
path: "@root/test-fixtures/stdlib/UsesArchiveZip.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, archive, zip]
aliases: [Uses Archive Zip]
grammar: "[[grammar/pudu]]"
---

# Uses Archive Zip

## Purpose and interface

Executable fixture for `Std.Archive.Zip`. It writes two entries, one short and one of 200 repetitions of a sentence, and reads them back in directory order. It checks names with path separators, exact round trips for both entries, that the compressed archive is under a quarter of the long text, that a missing name is not found, that noise that does not compress is stored and still reads back, that bytes without a directory are refused, that a truncated archive is refused, that a stored entry round trips and is marked stored, that an empty archive holds no entries, and that an empty file inside an archive is still an entry.

## Grill Log

- **Q:** Why is content that does not compress written as stored rather than compressed? **A:** The file comment says content that does not compress is stored rather than made larger. The noise entry in test 7 checks that such an entry still reads back exactly.

## Referenced by

[[00-INDEX]]
