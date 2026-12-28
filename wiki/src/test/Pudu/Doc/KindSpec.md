---
type: module
path: "@root/test/Pudu/Doc/KindSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, documentation, kind]
aliases: [Doc Kind Spec]
---

# Doc Kind Spec

## Purpose and interface

Exports `testDocKind` and `testShapedEntries`, registered in [[Documentation Spec]]. It checks the kind records of
[[Doc Kind]], the template entries of [[Doc Index]], the API exports of [[Cli Api]], and the built-in
catalogue of [[Builtin Templates]]. The properties share one compiled fixture so the four consumers are
compared on the same program.

## Governance and algorithm

The properties assert six groups of facts:

| Group | Assertion | Consumer |
|---|---|---|
| Kind records | `kindForm` and `formFacts` agree for every form; every form enumerated by `KindForm` has a record | [[Doc Kind]] |
| Kind header and owner | `kindHeader` renders each form's header and `kindOwner` names a method's owner, and `Nothing` where a form has none | [[Doc Kind]] |
| Template entries | an exported and a private template each carry the authored header, the comment, the source order, and the lifecycle | [[Doc Index]] |
| API exports | an exported template appears in `pudu api --json` with its `shape` and lifecycle | [[Cli Api]] |
| Shaped entries | a function and a type bounded by a shape carry their header, comment and lifecycle, each exactly once, and no entry has a generated name | [[Doc Index]] |
| Repeated entries | an index of several files lists each declaration once, where it is first met | [[Doc Index]] |
| Built-in catalogue | every name in `builtinTemplates` is recognised by `isBuiltinTemplate` and reported by the expander, completion, hover and semantic tokens | [[Builtin Templates]] |

A form added to `KindForm` without a record fails the property, because the record table is written
exhaustively and the enumeration is compared against it.

## Negative logic

- No assertion reads a kind from source text. Expected values come from the compiled entries and their rendered output.
- A private template must not appear in `pudu api --json`.

## Gaps

- The `kind:` search filter is checked by the website's own suite, not here.

## Grill Log

- **Q:** Why one property for the kind records and the templates rather than one per consumer? **A:** The consumers must agree on the same kind and header. One compile of one fixture makes a disagreement a single failing assertion. _Rejected:_ a property per consumer, each compiling its own fixture.
- **Q:** Why enumerate `KindForm` rather than list the expected kinds? **A:** The enumeration is the list of forms the type has, so a new form is covered without editing the expectation. _Rejected:_ a hand-written list of kinds in the test.

## Referenced by

[[src/Pudu/Doc/_MOC]] · [[Documentation Spec]]
