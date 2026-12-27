---
type: module
path: "@root/test-fixtures/stdlib/UsesTyped.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, typed, validation, settings]
aliases: [Uses Typed]
---

# Uses Typed

## Purpose and interface

Executable fixture for [[Std App Typed]], [[Std App Typed Texts]], [[Std App Settings]] and [[Std Json Rules]]. Its exported `main` returns the number of held assertions.

The fixture declares request types for a path, a query with a list, a choice and defaults, a header renamed by an attribute, and a body with a required nested record, and a settings type with a secret, a list, a truth and an optional record. Its request groups check that one request reads into all four parts, that a query list takes every value written and a choice is read by name, that every mistake in one request is reported together under its location, that a rule on a field and a rule across fields are both reported, and that a missing body, an unsupported media type and a body that is not JSON each give their refusal. A form group checks that form text is decoded and a nested record is read from dotted names, that a bad query value is refused, that a missing body reads as absent, and that a `+json` media type reads as JSON. An answers group checks that a handler receives the read value, that a refusal answers 422 with its `errors` extension, that a malformed body answers 400, and that an unsupported type answers 415. The settings group checks that a settings document reads nested values, a secret and a list, that a bad configuration reports every mistake on its own line without repeating the value that was wrong, and that a missing file is refused. The last group checks that a list of five thousand wrong values reports exactly one hundred problems.

## Grill Log

- **Q:** Should every mistake be checked against its exact text? **A:** Yes. The fixture compares the whole reported message, so a change in wording is a visible change in the expected lines.
- **Q:** Should a bad settings value be repeated in the message? **A:** No. The fixture asserts that a value written in the wrong setting does not appear in the explanation.
- **Q:** Should the number of reported problems be bounded? **A:** Yes. The fixture asserts that a list of five thousand wrong values reports one hundred.

## Referenced by

[[Std App Typed]] · [[Std App Typed Texts]] · [[Std App Settings]] · [[Std Json Rules]]
