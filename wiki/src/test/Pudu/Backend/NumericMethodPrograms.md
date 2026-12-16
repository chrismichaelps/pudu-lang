---
type: module
path: "@root/test/Pudu/Backend/NumericMethodPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Numeric Method Programs]
---
# Backend Numeric Method Programs

Exports numericMethodSuccessPrograms and numericMethodRefusalPrograms (#1218).

Success programs cover the Int methods (toFloat, abs, signum, min, max, clamp,
pow, toTextRadix) and the Float64 methods (toInt, roundToInt, floor, ceil, round,
roundTiesEven, trunc, abs, isNan, isFinite, toTextFixed). They use the least Int in
abs and radix, a clamp whose bounds are inverted, a power with a zero, negative
and huge exponent, radix clamping at both ends, ties and halves, NaN and the
infinities, and negative zero in fixed-digit text. Expected output is fixed text.

Refusal programs cover a power past the Int range and the least Int under abs.

## Grill Log

- **Q:** Why test the least Int under abs and radix? **A:** Negating the least Int is the one overflow point for abs, and the radix digit loop has the same magnitude problem. Both paths are exercised.
- **Q:** Why test clamp with lower above upper? **A:** The lower bound is checked first, so an inverted range answers the lower bound. That is the documented rule, and the test pins it.
- **Q:** Why test a zero, negative and huge exponent for pow? **A:** An exponent at or below zero answers 1, including for a zero base. The huge exponent checks the refusal path that avoids forming the power.
- **Q:** Why test ties and negative zero in toTextFixed? **A:** Ties are decided by the exact binary value, and a value that rounds to zero keeps its sign. Both are visible only at the edges, so each is checked.

## Referenced by

[[Backend Module Programs]] · [[Backend Text Collection Programs]] · [[Eval Builtin Numeric Method]] · [[Lower Kernel Numeric]]
