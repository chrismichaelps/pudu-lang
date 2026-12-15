---
type: module
path: "@root/test-fixtures/stdlib/UsesValidate.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, validate, forms]
aliases: [Uses Validate]
---

# Uses Validate

## Purpose and interface

Executable fixture for [[Std Validate]]. Its exported `main` returns the number of held assertions.

Single rules are checked at their boundaries: presence rejects empty and whitespace-only text, length
rules are checked at each end and exactly, `OneOf` accepts only stated options, `Whole` and `Between`
reject decimals, letters, and out-of-range numbers, and `Only` accepts only stated characters. A
`Judged` rule carries a program-written predicate with its own description.

Form checks report every failing rule for a field at once, in the order the rules were given. A field
with no rules passes. A whole form is checked field by field in declaration order, and the report
names each failing field on its own line. Two reports can be combined. A cross-field rule compares two
values, such as a password and its confirmation, and reports its failure on the confirmation field. The
fixture also checks that validation does not trim its input and that rule descriptions read as text.

## Grill Log

- **Q:** Should a failure repeat the value that was sent? **A:** No. The report names the expected rule
  only, because echoing a submitted value into a rendered report would carry its markup into the page.
- **Q:** Should a validator stop at the first failing rule? **A:** No. A person correcting a form needs
  the full list, so every rule for a field is evaluated and every failing field is reported together.
- **Q:** Should validation trim surrounding spaces before checking length? **A:** No. The sender knows what
  was meant, so the check reads the value exactly as it arrived.

## Referenced by

[[Std Validate]]
