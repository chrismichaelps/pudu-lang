---
type: module
path: "@root/src/Pudu/Backend/Runtime/Host/Numeric.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, numeric, backend]
aliases: [Backend Runtime Host Numeric]
---

# Backend Runtime Host Numeric

## Purpose and interface

Native runtime parts for the built-in `Int` and `Float64` methods that are not float
kernels (#1218). Each entry names a part, the parts it depends on, and its lines of
native output. The native lowering in [[Lower Kernel Numeric]] calls these parts, and
each answers what the evaluator answers for the same operands.

```haskell
hostNumericParts :: [(Text, [Text], [Text])]
```

Parts, by group:

- Integer parts (`int_abs`, `int_signum`, `int_min`, `int_max`, `int_clamp`) work on
  the signed value. `int_abs` reports the least Int as not fitting, so the guard
  refuses it before the part runs.
- `int_pow` runs repeated squaring. A separate fit part reports whether every step
  stayed within 64 bits, which is what the guard checks.
- `int_radix` writes the magnitude in the clamped base into a fixed buffer, working
  from the end. The magnitude of the least Int is taken as an unsigned value, so it
  has an exact digit string. A 66-byte buffer covers the widest case.
- `float_is_nan` and `float_is_finite` decode the bit pattern and test it.
- `float_round_whole` reports whether the half-away rounded value lies within the
  Int bounds, and `float_round_to_int` converts it. The bounds are the exact powers
  of two as doubles.
- `float_fixed` writes the value with the clamped fraction digits through the
  platform's fixed-point formatter, which rounds the binary value. NaN and the
  infinities are returned as text without formatting. The 400-byte buffer holds the
  widest finite value with 64 fraction digits.

## Grill Log

- **Q:** Why take the least Int's magnitude as an unsigned value in the radix part? **A:** The positive counterpart of the least Int is not an Int. Negating through unsigned arithmetic keeps its digits exact.
- **Q:** Why is the fixed-digit buffer 400 bytes? **A:** The widest finite value has 309 integer digits, a point, 64 fraction digits and a sign, which is under 400. The text is never truncated.
- **Q:** Why does the refusal not live in this module? **A:** The lowering guards with the shared overflow report. This module holds only the non-refusing bodies and the fit test the guard calls.
- **Q:** Why test the rounded value against the Int bounds? **A:** The Option answer must be None exactly when the rounded value is outside Int, as in the evaluator.

## Referenced by

[[src/Pudu/Backend/Runtime/Host|Backend Runtime Host]] · [[src/Pudu/Backend/Runtime/Host/Math|Backend Runtime Host Math]] · [[Lower Kernel Numeric]] · [[Numeric Method Identity]]
