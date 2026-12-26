---
type: module
path: "@root/test-fixtures/stdlib/UsesNormal.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text]
aliases: [Uses Normal]
---

# Uses Normal

## Purpose and interface

Checks [[Std Text Normal]]: the laws its forms obey and the answers it states. `main` returns the number of statements that
fail, which is `stated()` plus the sum of `laws(text)` over every text in `TEXTS`. The answer is `0` when every statement
holds.

- `stated`: thirteen pairs of a form applied to a text and its stated answer, and four `sameFolded` answers, two true and
  two false.
- `laws`: for each text in `TEXTS`, the forms `nfc`, `nfd`, `nfkc`, `nfkd` and `folded` are each idempotent; `nfc` of `nfd`
  equals `nfc`; `nfd` of `nfc` equals `nfd`; `nfkc` of `nfkd` equals `nfkc`; and `sameFolded` holds between a text and
  its `nfd`.
- `TEXTS`: a table of texts whose forms differ in the ways the tables hold: the empty text, plain letters, marks out of
  order, Hangul syllables and jamo, width variants, a ligature, a text of marks alone, a dotted and a dotless capital I,
  and Greek sigma in its three forms.

## Algorithm and invariants

- The laws are checked for each text on its own, so one text cannot hide a failure in another.
- A form is checked against itself after one application, so the answer must not change on a second application.
- The stated answers are written out as text literals in the fixture.

## Failures and negative logic

A wrong statement adds one to the count, and `main` returns the count, which must be zero. A text the checker rejects
fails before `main` runs.

## Grill Log

- **Q:** Why check laws on every text as well as the stated answers? **A:** A stated answer covers one text, and a law
  such as joining after taking apart is checked on each text in the table. Resolved 2026-12-25, refs #1386.
- **Q:** Why one number for the whole result? **A:** The spec reports one value, and the number counts the statements that
  failed.

## Referenced by

[[Std Text Normal]] · [[Uses Normal Cases]]
