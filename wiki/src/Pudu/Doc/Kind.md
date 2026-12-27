---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Doc/Kind.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: SHALLOW
coupling: 1.0
interface_stability: 0.8
tags: [module, shallow]
aliases: [Doc Kind]
---

# Doc Kind

## Purpose

Name the forms a documented declaration takes and hold, in one table, everything the tools ask about a form.

## Interface

### Signatures

```haskell
data DocKind = ... | DocTemplate !HeaderDoc | DocShapedFunction !HeaderDoc | DocShapedType !HeaderDoc
data HeaderDoc = HeaderDoc { headerText :: !Text, headerExported :: !Bool }
data KindForm = ConstantForm | TypeForm | TemplateForm | TraitForm | DeriveForm | FunctionForm | TraitMethodForm | MethodForm | MacroForm | ForeignForm | AttributeForm
data KindFacts = KindFacts { factLabel, factNoun, factSection, factSpace, factCallable, factMember, factOffered, factSymbol, factCompletion, factToken, factModifier }
kindForm :: DocKind -> KindForm
kindFacts :: DocKind -> KindFacts
formFacts :: KindForm -> KindFacts
kindHeader :: DocKind -> Maybe Text
headerOnly :: DocKind -> Maybe HeaderDoc
kindOwner :: DocKind -> Maybe Text
```

The elided constructors of `DocKind` are the forms [[Doc Index]] already produced. `DocTemplate` is the
form of a `template` declaration; its payload is the rendered header and whether the declaration is
exported. `DocShapedFunction` and `DocShapedType` are a function and a type whose parameter is bounded by a shape;
their forms are `FunctionForm` and `TypeForm`, so every tool lists them with other functions and types.
`headerOnly` is the description of a name that binds no symbol. `KindForm` carries no payload, so it can be listed, and each field of `KindFacts` answers one
question a consumer asks about a form.

### Governance

- `kindFacts` is the only place that decides a form's label, listing section, namespace, callability,
  whether it belongs to another declaration, whether completion offers it, and its editor protocol
  numbers.
- [[Doc Json]], [[Doc Search]], [[Cli Api]], the language server and the prompt read the table and hold
  no list of kinds of their own.
- A new form does not compile until its record is written. The compiler's exhaustive match over
  `KindForm` is the enforcement; a consumer cannot fall through to a default.

### Linkage

- **Requires:** [[Doc Index]] for the constructors it describes.
- **Consumed by:** [[Doc Index]], [[Doc Json]], [[Doc Search]], [[Cli Api]].

`factNoun` is the word a consumer shows for the form in prose, and `factModifier` the qualifier a
method or trait member carries before it. `formFacts` is `kindFacts` over the payload-free form, so a
test can read the record of every form without constructing a declaration. `kindHeader` renders the
declared header of a form, and `kindOwner` names the owner a method is declared under, `Nothing` where a
form has none.

## Algorithm

`kindForm` maps each constructor to its payload-free form. `kindFacts` maps each form to its record.
Consumers call `kindFacts . kindForm` or `kindFacts` directly and never pattern match on `DocKind`.

## Negative Logic (Prohibited Paths)

- No consumer pattern matches on `DocKind` to decide a label, section, or protocol number.
- No catch-all case that classifies an unknown form. A form absent from the table is a compile error,
  not a silent default.
- No payload in `KindForm`: a form enumerated with its payload would make the table depend on data
  the declaration carries.

## Edge Cases

- A template has no callable signature, so `factCallable` is false for `TemplateForm`, and its
  header comes from `headerText` rather than from a scheme.
- An exported template is listed as an export of its module. A template that is not exported is
  indexed with `headerExported` false.

## Depth

DEPTH 0.40 (SHALLOW by intent). It is a table with one exhaustive function.

## Grill Log

- **Q:** Why two constructors for shape-bounded declarations and no new form? **A:** A reader looks for a function among functions. Only the source of its description differs: the header its author wrote, since no scheme covers it.
- **Q:** Why one table and not a case in each consumer? **A:** The consumers used catch-all cases, so
  a new kind was silently misclassified by whichever consumer had not been updated. _Rationale:_ one
  table makes the omission a compile error in one place. _Rejected:_ exhaustive cases repeated in
  every consumer, because each copy is a separate place to forget a form.
- **Q:** Why a payload-free `KindForm`? **A:** It can be enumerated, so a test covers every form
  without constructing a declaration for each. _Rationale:_ the payload varies by declaration, the
  form does not. _Rejected:_ a `KindForm` that carries the header or the type, which cannot be listed.

## Referenced by

[[src/Pudu/Doc/_MOC]] · [[Doc Index]] · [[Doc Json]]
