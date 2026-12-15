---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/ImplementationHead.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Runtime Implementation Head]
tags: [module, runtime, traits]
---
# Runtime Implementation Head

Own immutable ImplementationHead with ordered impl binder names, complete checked
target syntax and PendingHead/SelectedHead state. Installed methods share their
pending metadata; selected closures retain it without changing Function identity.
No Value dependency, evaluator work, type inference or runtime element inspection.

## Resolved Grill Log

Parameter order alone cannot match Pair[B,A] or nested Array[Array[A]]. Retain the
canonical alias-expanded head produced by checking. SelectedHead reserves later
explicit arguments for method-local parameters. Eval Type Witness owns matching;
this closed data boundary avoids a recursive Value/module dependency.

## Grill Log

- **Q:** In what order are binders recorded?
  **A:** In declaration order, so a method's explicit arguments line up with the parameters as written.
- **Q:** Is the target stored as written?
  **A:** No. The target is already canonical and alias-expanded when the head is built, so every installed method compares the same spelling.
- **Q:** How do method-local parameters take their positions?
  **A:** A selected head reserves the later explicit argument positions for them, so the caller's arguments never collide with a method's own parameters.

## Referenced by

[[Eval Value]] · [[Eval Install]] · [[Eval Type Witness]] · [[Pudu Cabal Manifest]] · [[Runtime Witness Selection Delivery]]
