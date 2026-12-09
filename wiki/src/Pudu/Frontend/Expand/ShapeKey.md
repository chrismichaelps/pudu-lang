---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Expand/ShapeKey.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 1.0
interface_stability: 0.9
tags: [module, medium, expand, shape]
aliases: [Shape Key, Expand Shape Key]
---

# Shape Key

## Purpose

Give every record shape a position-free identity, so that one shape written in two template bodies is recognised as one shape. Before this key existed, the key contained source positions, and the same nested record from two bodies became two distinct types. Fixes #1154.

## Interface

- `recordKey` returns the key of a record shape. The key covers mutability, the field names, and a structural spelling of every type form in the record. Source spans are ignored, so two occurrences of the same shape from different positions produce equal keys.

## Governance

- **Position-free.** Spans never enter the key. A key depends only on what the shape says.
- **Structural over every type form.** Each type form has its own spelling in the key, so two shapes that differ in any field, mutability flag, or type argument produce different keys.
- **Used by hoisting.** [[Expand Template]] keys each nested record with `recordKey` before it generates a name for it. A key that has already been named returns that name, so equal shapes anywhere in a module share one generated type.

## Algorithm

Walk the record's fields in their declared order. Emit the mutability flag, each field name, and the structural spelling of its type. Compare keys for equality. No source position, counter, or environment enters the computation.

## Negative Logic (Prohibited Paths)

- No span, token offset, or source-position data in the key.
- No filesystem access and no state. The key is a pure function of the record.
- Refinement types are excluded from shape naming in [[Expand Template]]. The key itself does not special-case them.

## Edge Cases

- A record nested inside another record contributes its own structural spelling to the outer shape.

## Verification

- A Lean 4 model of shape naming, PuduShapeNames, states four properties. A seeded alias names every nested occurrence of its shape. Every returned name is declared with that shape. Equal shapes anywhere in a module receive one name. Generated names are distinct. Each is proved with only the standard axioms.
- The property "record shapes a template nests are named by the module's record declarations" in `test/Pudu/Frontend/TemplateScopeSpec.hs` checks the same behaviour through the compiler.

## Depth

DEPTH 0.5 (MEDIUM). One pure function that defines what makes two record shapes the same.

## Grill Log

- **Q:** Why name nested shapes after declarations instead of making anonymous records structural? **A:** Records are nominal. Letting a declaration name a generated shape keeps every declared type distinct, and only gives a name to a type no program could otherwise write. _Rejected:_ requiring callers to avoid templates that nest records.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Expand Template]] · [[Template Hygiene]] · [[Std Types Web]] · [[Std Types Ui]] · [[Std Types Logic]]
