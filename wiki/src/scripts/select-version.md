---
type: module
path: "@root/scripts/select-version.py"
fidelity: Active
domain: "Release Tooling"
subsystem: "[[Standard Library]]"
tags: [module, tooling, script, version]
aliases: [Select Version Script]
---

# Select Version Script

## Purpose

Points the workspace at a versioned package series by rewriting the `packages:` line of `cabal.project`.

## Interface

```text
select-version.py <series>
```

`<series>` has the form `v0.1`. Prints `selected <series>` on success.

## Algorithm

Validate the series name and load the package in that directory. Require its version to belong to the
series. Replace the single `packages:` line in `cabal.project` with the series path, write the result to a
temporary file, and rename it over the project file.

## Negative Logic (Prohibited Paths)

- No selection is written for a series whose package version does not match its directory.
- No project file is modified unless the `packages:` field is present exactly once.

## Grill Log

- **Q:** Why is the project file replaced by rename rather than edited in place?
  **A:** An interrupted write would leave a half-written workspace description, so the new contents are
  written beside it and moved into place.

## Referenced by

Release Tooling
