---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Readable.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: MEDIUM
coupling: 1.0
interface_stability: 0.9
tags: [module, medium]
aliases: [Type Readable]
---

# Type Readable

## Purpose

Render a checker type as a reader can write it. A record shape that template
expansion named, with the prefix `__PuduTemplate_`, is shown as its fields,
`{ a: Int }`, recursively up to 8 levels. A generated name is replaced only as
a whole name, so `_1` never rewrites part of `_12`.

## Interface

```haskell
readableTypeWith :: Monad m => (NominalId -> m (Maybe [(Text, Type)])) -> Type -> m Text
```

The field lookup is an argument. The checker environment and unification both
supply their own lookup, so neither module imports the other to render a type.

### Linkage

- **Requires:** [[Type Value]].
- **Consumed by:** [[Type Unify]] (`mismatch`, `renderResolved`, `readableOwner`) and [[Type Env]] (integer literal mismatch).

## Algorithm

Structural recursion over the type. A nominal type whose name carries the
generated prefix is looked up through the supplied function; a found shape
renders as its fields, and each field type is rendered at one level deeper.
Any other nominal type renders through [[Type Value]] (`nominalName`, `renderType`).
Past the depth limit the generated name stays as written.

## Negative Logic (Prohibited Paths)

- No rewriting of a name the reader could have written, and no unfolding of a
  name that the lookup does not recognise.
- No evaluation, no trait resolution, and no change to the type itself; the
  output is text only.

## Edge Cases

- A name that is a prefix of another (`_1` and `_12`) is replaced only when the
  whole name matches.
- Expansion stops after 8 levels, so a shape that nests deeper is cut off
  rather than expanded without bound.

## Depth

DEPTH 0.3 (MEDIUM). It is a pure rendering seam with one lookup argument, kept
apart so the environment module stays under the delivery size limit.

## Grill Log

- **Q:** Why unfold generated names in diagnostics? **A:** No program can write `__PuduTemplate_1`, so a message naming it cannot be acted on; the shape is what the reader wrote. Refs #1173.
- **Q:** Why a separate module rather than a function in the environment module? **A:** The environment module already exceeds the size limit and cannot import unification; a pure function over a lookup serves both. _Rejected:_ duplicating the renderer in both modules.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Unify]] · [[Type Env]]
