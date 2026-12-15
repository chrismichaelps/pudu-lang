---
type: module
path: "@root/scripts/set-version.py"
fidelity: Active
domain: "Release Tooling"
subsystem: "[[Standard Library]]"
tags: [module, tooling, script, version]
aliases: [Set Version Script]
---

# Set Version Script

## Purpose

Writes a new version into a package's version source, refusing a version that belongs to another series
or moves backwards.

## Interface

```text
set-version.py <version> [--package <dir>]
```

`<version>` has three numeric components without leading zeros. Prints the package path with the old and
new versions on success.

## Algorithm

Load the package with series change allowed and require the new version to sit in the package's own
series. Require it not to be lower than the current version. For a Cabal manifest, replace the single
`version:` line; for a text source, write the version and a newline. When the contents change, write a
temporary file beside the source with the same permissions, sync it, confirm the source has not changed
since it was read, and rename it over the source.

## Negative Logic (Prohibited Paths)

- No version is written into a series directory other than its own.
- No version lower than the current one is written.
- No source is replaced if it changed between reading and writing.

## Grill Log

- **Q:** Why is the source re-read just before the rename?
  **A:** A concurrent edit between reading and writing would be overwritten, so the write is refused and
  the caller retries.

## Referenced by

Release Tooling
