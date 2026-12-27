---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Manifest/Parse.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Compiler]]"
grammar: "[[grammar/haskell]]"
tags: [module, packages, manifest]
aliases: [Compiler Manifest Parse]
---

# Compiler Manifest Parse

## Purpose and interface

The text of a `pudu.toml` as a `Manifest`, with no file access. `parseManifest` keeps going past what it does not know. `[package]`, `[dependencies]`, `[workspace]`, `[app]`, `[install]` and `[native.*]` fill their fields, and a list may span lines.

A `Dependency` carries a `DependencySource`: a registry requirement, a repository with its revision and the directory in it, a path, or why it cannot be read. A dependency's table is refused when it has a key it does not take.

[[Compiler Manifest]] re-exports these names and does the reading.

## Grill Log

- **Q:** Ignore an unknown key in a dependency's table, as elsewhere in the file? **A:** No. _Rationale:_ `dir` was ignored, and the package at the top of the repository was installed in place of the one asked for. _Rejected:_ a warning.
- **Q:** Why apart from [[Compiler Manifest]]? **A:** [[Package Workspace]] parses manifests, and [[Compiler Manifest]] uses it to find what a project reaches.

Resolved Grill Log: behaviour covered by `test/Pudu/Package/WorkspaceSpec.hs` and `test/Pudu/PackageSpec.hs`.

## Referenced by

[[Compiler Manifest]] · [[Package Workspace]]
