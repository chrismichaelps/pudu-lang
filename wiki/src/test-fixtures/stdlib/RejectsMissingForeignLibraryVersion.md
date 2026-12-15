---
type: module
path: "@root/test-fixtures/stdlib/RejectsMissingForeignLibraryVersion.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Missing Foreign Library Version]
grammar: "[[grammar/pudu]]"
---

# Rejects Missing Foreign Library Version

## Purpose and interface

Refusal fixture for a foreign library declared with a version that the platform does not provide. The block `foreign "nosuchlibrary" version "9"` declares `absent` over the symbol `definitely_not_here`, and `main` calls it inside `unsafe(foreign)`. The file comment states that the refusal names the file names that were asked for, and that a declared version must appear among them, because platforms write the version into the library name.

## Grill Log

- **Q:** Why must the declared version appear in the names the loader asks for? **A:** The file comment says each platform writes the version inside the library file name, and the unversioned name is usually a link that exists only where development headers are installed. A version missing from the asked names would load the wrong file.

## Referenced by

[[00-INDEX]]
