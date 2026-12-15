---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Integer/Word128.hs"
fidelity: Active
aliases: [Backend Word128 Kernel]
---
# Backend Word128 Kernel

Export word128Runtime, word128RuntimeParts and word128RuntimeDependencies.
Data.Text is the sole dependency. The complete runtime concatenates the
ordered catalogue; the dependency query returns value for known helpers,
plus zero/left/compare/sub for division, and no dependencies for value or
unknown names. C definitions precede consumers and use static inline linkage.

Implement [[Native Word128 Kernel Contract]]: two-word zero/comparison,
carry addition, modular subtraction, safe shifts, full-product overflow and
bounded quotient/remainder. No headers, IO, allocation or language admission.

## Grill Log

- **Q:** Which linkage do the two-word C definitions use? **A:** Static inline linkage, with definitions ordered before their consumers.

- Both high-word carries contribute to addition overflow.
- Four 32-bit limbs keep each multiplication accumulator within uint64_t.
- Every shift count is guarded before a C shift expression executes.
- Long division preserves the 129th remainder bit before reduction.
- Selectable dependencies retain the complete compatibility view unchanged.

## Dependencies and consumers

[[Native Word128 Kernel Contract]] · [[Pudu Cabal Manifest]]

## Referenced by

[[src/_MOC]] · [[Native Wide Value Publication]]
[[Native Word128 Kernel Contract]] · [[Native Word128 Tests]] · [[Pudu Cabal Manifest]]

## Referenced by

[[src/_MOC]] · [[Native Word128 Publication]]
path: "@root/src/Pudu/Backend/Runtime/Integer/Word128.hs"
fidelity: Active
aliases: [Backend Word128 Kernel]
grammar: "[[grammar/haskell]]"
---
# Backend Word128 Kernel

## Purpose and interface

Export word128Runtime :: [Text], a pure ordered C11 kernel used by the later
Int128/UInt128 runtime adapter and actual compiled tests. Data.Text is the only
import; no source syntax, semantic analysis, evaluator, IO or new dependency.

## Algorithm and invariants

Implement [[Native Wide Integers]]: two uint64_t words, zero/compare, carry
addition, modular subtraction, bounded safe left/right shifts, full product
overflow detection using four 32-bit limbs and bounded quotient/remainder with
an explicit zero-divisor result. Functions have pudu_word128_ names and static
inline linkage. Definitions precede their consumers. The kernel emits no
headers; callers provide stdint.h. No global state or allocation.

## Resolved Grill Log

- **Q:** Lose carry when high words overflow before low carry is added? **A:** Track both carries and OR them.
- **Q:** Can product accumulation overflow uint64_t? **A:** A product plus result limb plus carry is at most 2^64-1.
- **Q:** Shift by 64 or 128? **A:** Separate zero, subword, crossword and out-of-range paths before every C shift.
- **Q:** Divide by zero or drop the 129th remainder bit? **A:** Return an explicit zero flag, and preserve the extra bit before reduction.
- **Q:** Change existing scalar ABI now? **A:** No; production selection and typed admission are later integrations.

## Dependencies and consumers

[[Native Wide Integers]] · [[Native Word128 Tests]] · [[Pudu Cabal Manifest]]

## Referenced by

[[src/_MOC]] · [[Backend Module Map]] · [[Native Wide Integer Delivery]]

## Selectable catalogue (#502)

Export word128RuntimeParts :: [(Text, [Text])] and
word128RuntimeDependencies :: Text -> [Text]. The existing word128Runtime
concatenates the catalogue unchanged. Every helper depends on word128_value;
divide additionally depends on zero/left/compare/sub. No raw arithmetic changes.
Resolved Grill Log: minimal selections must compile without unused static
helpers; the old full executed corpus must remain unchanged. Consumer:
[[Backend Wide Integer Values]] and [[Native Wide Value Tests]].
