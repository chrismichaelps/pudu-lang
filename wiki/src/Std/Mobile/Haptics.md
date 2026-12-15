---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Haptics.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, haptics, unstable]
aliases: [Std Mobile Haptics]
---

# Std Mobile Haptics

## Purpose and interface

Tactile feedback on a mobile device. Marked `@unstable("mobile")`.

- `type Style = Selection | ImpactLight | ImpactMedium | ImpactHeavy | ImpactRigid | ImpactSoft
  | NotifySuccess | NotifyWarning | NotifyError`.
- `styleCode(style) -> UInt32`: the wire code, from the `STYLE_CODE` table (0 to 8).
- `play(style) -> Bytes`: triggers the feedback pattern.

## Grill Log

- **Q:** Why is the style-to-code mapping a constant table?
  **A:** Each style has one fixed code, so a table keyed by the style is the single place the codes are
  written, and the lookup has a default for any unmapped style.

## Referenced by

Std Mobile
