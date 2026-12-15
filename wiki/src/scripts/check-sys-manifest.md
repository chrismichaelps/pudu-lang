---
type: module
path: "@root/scripts/check-sys-manifest.py"
fidelity: Active
domain: "Release Tooling"
subsystem: "[[Standard Library]]"
tags: [module, tooling, script, native, parity]
aliases: [Sys Manifest Check]
---

# Sys Manifest Check

## Purpose

Verifies that the native shim's symbol table and the declarations in `Std.Sys.Native` agree one to one,
that the table is in strict ASCII order, and that each selector query names the constant the shim answers.

## Interface

```text
check-sys-manifest.py
```

Prints a single success line with the symbol and selector counts, or reports each mismatch on standard
error and exits with status 1.

## Algorithm

Read the symbol registrations from the shim source and the foreign symbol names from `Std.Sys.Native`.
Report duplicates, names missing on either side, and an unsorted table. Parse the selector tables from
the constants header, then walk every standard-library file and check each selector query against the
table, along with the C name in the preceding documentation line.

## Negative Logic (Prohibited Paths)

- No success line is printed while any symbol is missing on either side.
- No selector is accepted when its documented name is not among the names its table answers.

## Grill Log

- **Q:** Why is the table order checked as well as its contents?
  **A:** The native side searches the table by binary search, so an out-of-order table is wrong even
  when every name is present.

## Referenced by

Release Tooling
