---
type: module
path: "@root/src/Pudu/Backend/Runtime/Text/Number.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Text Number]
---
# Native Text Number

## Purpose and interface

Export textNumberRuntimeParts and textNumberRuntimeDependencies: reading an
Int (base 10 or arbitrary radix 2–36) or a Float64 back out of text, for
`toInt`, `toIntRadix`, and `toFloat`.

| Part | Provides |
| --- | --- |
| text_int_read | `pudu_text_parses_int` and `pudu_text_int_of` |
| text_int_radix_read | `pudu_text_parses_int_radix` and `pudu_text_int_radix_of` |
| text_float_read | `pudu_text_parses_float` and `pudu_text_float_of` |

## Semantics

`Eval.Builtin.TextNumber` decides what is a number. An Int is an optional
sign and one or more ASCII digits inside the platform Int range, leading
zeros allowed; `-0` is zero. `toIntRadix` admits radices `2..36` with
case-insensitive ASCII digits (`0`–`9`, `a`–`z`, `A`–`Z`) and answers `0`
(yielding `None`) for any radix outside `2..36`. A float is an optional sign,
digits with at most one point and digits on at least one side, and an optional
`e`/`E` exponent with its own sign and one to six digits. The value is the
correctly rounded binary64 of the digits, negated afterwards, so `-0.0` keeps
its sign; an infinite result is not a number.

## Optimization strategy

- `pudu_text_int_read`: uses a SWAR 8-digit chunk parser
  (`parse_eight_digits_unrolled` on little-endian hosts) for runs of 8+ ASCII
  digits, skips per-digit overflow checks when the remaining digit count after
  leading zeros is at most 18, and uses precomputed `cutoff`/`cutlim` instead
  of per-digit division for 19-digit boundaries.
- `pudu_text_int_radix_read`: uses a 256-byte ASCII-to-digit lookup table
  (`0..35` or `0xFF`) with precomputed `cutoff = limit / radix` and
  `cutlim = limit % radix` outside the loop.
- `pudu_text_float_read`: uses Clinger's exact binary64 fast path (≤15
  significant digits and net decimal exponent in `[-22, 22]`, scaled once by a
  23-entry `double` power-of-10 table — zero allocation, exact IEEE-754
  rounding, locale-independent) before falling back to a 128-byte stack buffer
  with `strtod` (allocating on the heap only for inputs longer than 119 bytes).

## Grill Log

- **Q:** Which radixes does reading an integer from text accept? **A:** Base 10 or any radix from 2 to 36.

- **Q:** Why a validity test and a separate read? **A:** Lowering builds
  `Some`/`None` in Core from the two, so no C code has to know an Option's
  layout. Parsing twice costs little next to building the option.
- **Q:** Is Clinger's fast path + `strtod` fallback bit-identical to the
  evaluator? **A:** Yes. When the significand fits in 53 bits (`<= 9007199254740991`,
  i.e. at most 15 significant digits) and `|exp10| <= 22`, both the significand
  and `10^|exp10|` are exact in IEEE-754 binary64, so a single IEEE-754 multiply
  or divide rounds once and is guaranteed bit-exact. Every other admitted input
  falls through to `strtod` using a stack buffer (or heap only above 119 bytes),
  with only validated digits handed to it so locale and hex forms never enter.
- **Q:** Overflow while reading digits? **A:** Precomputed `cutoff` and
  `cutlim` against `2^63` for negative numbers and `2^63 - 1` for positive ones
  avoid per-digit division while matching the exact `Int64` bounds.

## Dependencies and consumers

[[Native Text Methods]] · [[Backend Runtime Integer]]

## Referenced by

[[Backend Runtime]] · [[Native Runtime Dependencies]] · [[src/Pudu/Backend/_MOC]]
