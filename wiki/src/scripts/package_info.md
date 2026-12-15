---
type: module
path: "@root/scripts/package_info.py"
fidelity: Active
domain: "Release Tooling"
subsystem: "[[Standard Library]]"
tags: [module, tooling, script, package]
aliases: [Package Info Script]
---

# Package Info Script

## Purpose

Shared helper that loads and validates a versioned package: its directory, toolchain file, version
source and required contents.

## Interface

`load_package(root, requested=None, *, allow_series_change=False)` answers a tuple of the package
directory, its version text and its toolchain configuration.

When `requested` is omitted, the package is taken from the `packages:` line of `cabal.project`.

## Algorithm

Resolve the package and require it to sit directly under `packages/pudu` with a canonical series name.
Read the toolchain file and require schema 1, a backend name, and a version source. Read the version from
a Cabal manifest or a plain text file, require three numeric components, and require the directory to
match the version's series unless series change is allowed. Require non-empty `build` and `locateBinary`
commands, and require the library and licence files to exist.

## Negative Logic (Prohibited Paths)

- No package is loaded from a directory outside `packages/pudu`.
- No version with a leading zero in a component is accepted.

## Grill Log

- **Q:** Why is the series check skipped only when a caller allows a series change?
  **A:** Version bumps that move to a new series must read the old version before the move, so the
  caller opts in explicitly and ordinary loads keep the directory and version aligned.

## Referenced by

Release Tooling
