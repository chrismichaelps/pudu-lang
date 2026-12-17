---
type: module
path: "@root/test-fixtures/stdlib/UsesLocale.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text]
aliases: [Uses Locale]
---

# Uses Locale

## Purpose and interface

Checks translated text: a number selects among the plural forms the language actually has rather than comparing with one, and a missing translation can be found by a build rather than by a reader.

## Grill Log

- **Q:** How is a plural form chosen? **A:** By the forms the language has, not by a single comparison.

## Referenced by

[[00-INDEX]]
