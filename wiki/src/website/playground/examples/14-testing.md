---
type: module
path: "@root/website/playground/examples/14-testing.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Testing]
---

# Playground Example Testing

## Purpose and interface

Builds a suite with `Std.Test`: `succeeded`, `equals`, `errored`, `present`, `absent`, and `todo`
checks, a table-driven suite made with `Test.each` over leap-year rows, and a `Test.group` that
nests the suites. `main` lists the check names, runs the suite, prints each report line, and
returns the status from `Test.status`.

## Grill Log

- **Q:** Why does a `todo` check appear in the suite? **A:** It records an unwritten case with a
  reason, so the report shows it as pending rather than leaving it out of the count.

## Referenced by

website/playground/examples/13-compile-time · website/playground/examples/15-data-formats
