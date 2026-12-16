---
type: module
path: "@root/src/Pudu/Compiler/Lower/Kernel/Numeric.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, numeric, lowering]
aliases: [Lower Kernel Numeric]
---

# Lower Kernel Numeric

## Purpose and interface

Native primitives for the built-in `Int` and `Float64` methods that are not float
kernels (#1218). Each entry is keyed by the primitive name that
[[Numeric Method Identity]] gives the method, so the lowering finds it by the same
name the checker and the evaluator use.

```haskell
numericPrimitives :: [(Text, Primitive)]
```

The table covers `abs`, `signum`, `min`, `max`, `clamp`, `pow`, `toTextRadix`,
`roundToInt`, `isNan`, `isFinite` and `toTextFixed`. Float kernel methods are not
listed here: they already exist as kernel primitives under their prelude names.

Two entries carry a guard:

- `abs` refuses on the least Int, and `pow` refuses on overflow. Both use the
  overflow code and message that checked arithmetic uses for the same operation,
  so a native refusal reads like an evaluator refusal. Both overflow guards are
  `HelpedGuard` guards, so the refusal also prints the checked-arithmetic help line.
- `roundToInt` is an optional primitive. The optional form answers None when the
  rounded value is outside Int, and only then converts, so the conversion never sees
  a value it cannot represent.

## Grill Log

- **Q:** Why guard overflow instead of letting the host part abort? **A:** A guard can carry the shared overflow code and message. A host abort would produce a different text, and the two backends must refuse identically.
- **Q:** Why is `roundToInt` an optional primitive rather than a plain call? **A:** An out-of-range rounded value has no Int. The optional form decides range first, so the conversion is never asked for an unrepresentable value.
- **Q:** Why leave float kernel methods out of the table? **A:** They are already primitives under the kernel name. Listing them again would define each one twice.

## Referenced by

[[src/Pudu/Compiler/Lower/Kernel/Host|Kernel Host Primitives]] · [[Numeric Method Identity]] · [[Backend Runtime Host Numeric]] · [[src/Pudu/Compiler/Lower/Text|Lower Text]]
