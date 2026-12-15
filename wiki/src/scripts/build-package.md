---
type: module
path: "@root/scripts/build-package.py"
fidelity: Active
domain: "Release Tooling"
subsystem: "[[Standard Library]]"
tags: [module, tooling, script, build]
aliases: [Build Package Script]
---

# Build Package Script

## Purpose

Builds the selected package's executable through the backend commands in its toolchain file, and
confirms the result reports the package version.

## Interface

```text
build-package.py [--package <dir>]
```

Prints the path of the built executable to standard output. Build output goes to standard error.

## Algorithm

Load the selected package. Run its `build` command in the package directory. Run its `locateBinary`
command and require exactly one line naming a regular file. Run that executable with `version` and
compare the reply with the package version.

## Negative Logic (Prohibited Paths)

- No path is printed for a binary that does not report the package version.
- No `locateBinary` answer with more than one line is accepted.

## Grill Log

- **Q:** Why does the script run `version` on the built binary?
  **A:** A build can succeed while producing an executable from another version, so the reported version
  is checked before the path is handed on.

## Referenced by

Release Tooling
