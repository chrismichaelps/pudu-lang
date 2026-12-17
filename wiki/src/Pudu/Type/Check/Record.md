---
type: module
path: "@root/src/Pudu/Type/Check/Record.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 4.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Check Record]
---

# Type Check Record

The shared pattern/record substitution now preserves applied constructor fields,
so Higher{held: [1]} infers its named Array constructor. Generic constructors
must match complete arities; [[Type Unify]] refuses inferred partial applications.
Resolved Grill Log: constructor inference must retain the same arity rules as
explicit trait argument validation.

## Purpose

Check a record construction, and a variant that names its payload.

## Interface

```haskell
data CheckValue = CheckValue
  { valueOf      :: DeclaredTypes -> [Text] -> Located Expression -> Checker Type
  , valueAgainst :: DeclaredTypes -> [Text] -> Type -> Located Expression -> Checker Type
  }

recordType        :: CheckValue -> DeclaredTypes -> [Text] -> Span -> ModuleName -> [Located FieldInit] -> Checker Type
-- Field shape lookup is shared from Type Check Pattern.
namedVariantShapeFor :: DeclaredTypes -> Maybe ModuleName -> Checker (Maybe (NominalId, [Text], [(Text, Type)]))
-- constructRecord checks a construction against declared fields under given parameter replacements.
constructRecord :: CheckValue -> DeclaredTypes -> [(Text, Int)] -> Span -> Text -> NominalId -> [(Text, Type)] -> [(Text, Type)] -> [Located FieldInit] -> Checker Type
-- aliasedRecord expands an alias to the record it names.
aliasedRecord :: DeclaredTypes -> NominalId -> Checker (Maybe (NominalId, [(Text, Type)], [(Text, Type)]))
```

### Governance

- A field's value is an expression and an expression may be a record
  construction, so one direction is an argument. **Two directions are carried
  rather than one**: a field with a written value is checked *against* its
  declared type, so a literal of mixed implementations reaches the field's own
  type rather than being inferred on its own first.
- A generic record is instantiated at every construction: `Boxed{value: 7}` is a
  `Boxed[Int]`, and the field is checked against `Int` rather than against the
  declaration's rigid parameter, which nothing could satisfy.
- A variant that named its payload is built by naming it, and the names sit over
  the same positional payload — so the shared `namedVariantShapeFor` answers with the shape
  only when the declaration gave names and they match the payload's width.
- Every declared field must be supplied (`E3008`), and a field the type does not
  declare is `E3005` where it was written rather than at the construction.

### Linkage

- **Requires:** [[Type Env]], [[Type Formation]], [[Type Unify]], [[Syntax Tree]].
- **Consumed by:** [[Type Check Expression]].

## Algorithm

Look the declaration up, instantiate its parameters afresh, check each written
field against the type it was declared with, then name what is missing.

## Negative Logic (Prohibited Paths)

- No expression checking of its own — the record is the path back.
- No deciding what a variant's payload *is*; that is [[Type Formation]], which
  keeps the names beside it.

## Grill Log

- **Q:** Why does the record carry both directions? **A:** Because a field is an
  expectation, not an inference. _Rationale:_ a field declared
  `Array[dynamic Node]` accepts a literal of mixed implementations only if the
  field's type reaches the literal; inferring the literal first makes its
  elements disagree before the field is ever consulted. _Rejected:_ one
  direction and a unification afterwards, which is what that was.
- **Q:** What does `Owner.Name{...}` report when `Owner` is a type that declares no variant `Name`? **A:** E3034 `Owner has no Name`, the same as the unit-variant form, rather than E3007 `is not a record type`. A sum narrowed by `only` or `without` reaches this case for each variant it dropped. Refs #1172.
- **Q:** Can a record be constructed through a type alias? **A:** Yes. Aliases expand transparently, so `B{a: 1}` with `type B = A` builds an `A`, and `W{value: 2}` with `type W = Wrap[Int]` builds a `Wrap[Int]` whose fields are checked against `Int`. A generic alias's own parameters are instantiated fresh at each construction, as a generic record's are. An alias that does not name a fully applied record stays E3007. Refs #1174.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check Expression]] · [[grammar/pudu]]

## Canonical record owners (#761)

Record construction records its resolved canonical declaration owner at the construction span. Named sum payloads keep their variant tags in this record partition.

Resolved Grill Log: identity comes from the checked declaration, never import order or a basename guess. Preserve observable labels, lexical shadowing, field effects and failure provenance; no runtime filesystem lookup. See [[Canonical Runtime Owner Delivery]].

## Named payload field ownership (#761)

Reuse Type Check Pattern namedVariantShapeFor with the complete written construction path. Remove the duplicate basename-only namedVariantShape helper; positional construction help uses variantForPath as well.

Resolved Grill Log: field names and payload types come from one resolved owner/variant key. No runtime representation or field evaluation order changes in this partition. See [[Named Payload Field Delivery]].

## Named sum publication (#761)

Record VariantOwner with canonical owner, variant label and declaration-order field names before checking authored initializers.

Resolved Grill Log: carry checked owner and field order through syntax; preserve authored effects, diagnostics and cache identity. See [[Named Sum Publication]].

## Shorthand field facts (#872)

A shorthand field (`Plain{step}`) is a name read at the field's own span.
Checking records that name's type at the span, exactly as `step: step`
records its value through expression checking, so record construction,
record update and named payloads publish one solved fact per field value.

Resolved Grill Log: **Q:** Let lowering fall back to the declared field
type? **A:** No. _Rationale:_ the declared type of a generic field is the
rigid parameter, and the backend must not infer again; the solved fact is
the checker's product. _Rejected:_ a lowering-side lookup of the record
shape. No syntax, evaluation order or diagnostic change. See [[CHANGELOG]].
