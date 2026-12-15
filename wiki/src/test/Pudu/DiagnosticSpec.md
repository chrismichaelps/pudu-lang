---
type: module
path: "@root/test/Pudu/DiagnosticSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, diagnostic]
aliases: [Diagnostic Spec]
---

# Diagnostic Spec

## Purpose and interface

Property tests for the diagnostic value. The spec checks that:

- codes are accepted only in the valid groups (errors, warnings, notes) and the valid numeric range
- construction keeps the code, severity, span, and message, starts with no help and no related
  spans, and refuses a code from the wrong group
- the help and related-span decorators leave the other fields untouched and keep related spans in
  the order they were added
- diagnostics order by a key that covers every rendered field
- two diagnostics that differ only in identity render the same after sorting
- the error gate counts only error-severity diagnostics

Exports `diagnosticProperties`.

## Grill Log

- **Q:** Why does ordering cover every rendered field rather than the span alone? **A:** Diagnostics
  at one location must still come out in a stable order across runs, so the key includes severity,
  code, message, help, and related spans. The ordering test checks each field in turn.
- **Q:** Why is a related span's message part of the sort key? **A:** Two related spans on the same
  range would otherwise compare equal, and the rendered output would depend on insertion order.

## Referenced by

[[00-INDEX]]
