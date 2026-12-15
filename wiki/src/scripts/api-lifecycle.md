---
type: module
path: "@root/scripts/api-lifecycle.py"
fidelity: Active
domain: "Release Tooling"
subsystem: "[[Standard Library]]"
tags: [module, tooling, script, lifecycle, api]
aliases: [API Lifecycle Script]
---

# API Lifecycle Script

## Purpose

Schedules and checks the removal of deprecated standard-library exports against the policy file
`api-lifecycle.json` at the repository root.

## Interface

```text
api-lifecycle.py schedule <module> <name> --binary <pudu> [--package <dir>]
api-lifecycle.py check --binary <pudu> [--package <dir>]
```

- `schedule` appends a removal record, stamped with the selected package version as `deprecatedIn`,
  after confirming the export exists in that package. The policy file is replaced atomically.
- `check` verifies that exports deprecated in an earlier release still exist, and that exports whose
  removal release has been reached are gone.

## Algorithm

Load the selected package and check that the binary reports the same version. Read every record from
the policy, reject duplicates and malformed identities, then query the binary's API index for the
modules the active records name. `schedule` appends one record. `check` compares each active record
against the index: a record past its deprecation release must be absent, and a record in its
deprecation release must be present.

## Negative Logic (Prohibited Paths)

- No removal record is written for an export that the selected package does not contain.
- No check passes when the binary's API index reports a different version from the package.

## Grill Log

- **Q:** Why is the policy written through a temporary file and a rename?
  **A:** A partially written policy would leave the removal record set incomplete, so the file is
  replaced in one step.
- **Q:** Why does `check` only compare modules named by active records?
  **A:** The index is queried per module, so unrelated modules are not parsed for every check.

## Referenced by

Release Tooling
