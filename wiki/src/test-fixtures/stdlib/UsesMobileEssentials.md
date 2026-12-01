---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileEssentials.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, platform]
aliases: [UsesMobileEssentials Fixture]
---

# UsesMobileEssentials Fixture

Exercises [[Std Mobile Essentials]], [[Std Mobile Stream]] (`dirs`, `locale`, `font`, `pref`, `inputMode`, `announce`, `a11yQuery`), and [[Std Mobile Events]] decoding for `DIRS` (61), `LOCALIZED` (62), `PREF_VALUE` (63), and `A11Y_STATE` (64).

## Resolved Grill Log

- **Q:** What does this fixture cover? **A:** All 7 instruction encoders, all 4 event decoders, and typed parsing of sandboxed dirs, locale info, and accessibility flags on both interpreter and native C11 backends.

## Referenced by

[[Std Mobile Essentials]] · [[Std Mobile Stream]] · [[Std Mobile Events]]
