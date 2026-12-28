---
type: module
path: "@root/src/Pudu/Type/Check/Import.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.64
depth_status: MEDIUM
coupling: 5.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Check Import]
---

# Type Check Import

## Purpose

Give one consumer its view of the graph prepared by [[Type Interface Graph]]: the graph's collected
declarations overlaid with the consumer's import spellings, and the values and implementation
methods only this consumer receives, installed through [[Type Check Install]].

## Interface

```haskell
collectImportedDeclared :: ImportTypes -> Checker DeclaredTypes
declareImportedTypes :: DeclaredTypes -> ImportTypes -> Checker ()
```

## Governance

- Each interface is collected under its declaring module, so unqualified source spellings form canonical identities before consumer aliases are overlaid.
- Exported functions, foreign functions, opaque foreign handles, annotated constants, constructors, traits, and implementation methods publish canonical keys; consumer import spelling is only an alias to those keys.
- Imported implementations are installed only when their canonical trait identity is in `importedTraits`.
- Default methods use body-free availability metadata; dependency bodies and coherence checks never enter the consumer.
- Private nominal shells participate in formation under their declaring module but never publish names or constructors.
- Consumer spellings for exported aliases overlay the declaring interface's already-formed canonical alias target; aliases remain transparent instead of becoming fresh nominal identities at the import boundary.
- One canonical trait table is built across all imported interfaces before implementations are installed, so a default and its implementation may live in different modules.
- Installing a second visible trait method for the same concrete target/member reports `E3013` instead of overwriting the first scheme.
- The caller collects local declarations only after this outer environment exists.
- **Nothing here is formed once per graph.** Collection, constructors, trait members, and foreign
  functions come prepared from [[Type Interface Graph]]; only imported values and visible-trait
  implementation methods are installed per consumer, and only from interfaces that can contribute.
- A dependency's formation mistake is reported by that dependency alone, never once per importer.
- **An imported signature carries the restrictions it was declared under.** Unsafe capabilities and
  compile-time purity are properties of the function, not of the file it was written in. Without
  this an unsafe function became ordinary on import and a `comptime` one lost its transitive
  guarantee, so both boundaries held inside a module and dissolved at its edge.
- **Every name a value is reached by inherits those restrictions.** A module qualifier and an import
  alias are spellings, not different functions, so `Bindings.open`, `B.open`, and a selected `open`
  all require what the declaration asked for.

## Linkage

- **Requires:** [[Type Interface Graph]], [[Type Check Install]], [[Type Interface]], [[Type Env]], [[Type Formation]], [[Type Check Method]], [[Type Value]], [[Syntax Tree]].
- **Consumed by:** [[Type Check]].

## Algorithm

Collect each interface's exported shapes and private nominal shells under its own module identity, overlay consumer-visible canonical type names, build the imported set's canonical trait table, publish complete body-free schemes and methods under canonical keys, then bind the consumer's selected or qualified value aliases.

## Negative Logic (Prohibited Paths)

- No dependency traversal, filesystem access, body checking, coherence checking, import diagnostics, private declarations, basename method keys, or runtime linking.

## Edge Cases

- Two interfaces may both export `User` and `Show`; interface-local formation prevents the later basename from rewriting the earlier implementation head.
- Two modules may export aliases with the same basename over distinct private nominal types; each consumer spelling expands to its own canonical hidden identity.
- Importing a type without its trait installs the shape but no implementation methods.
- An imported trait default is available from metadata even though its function body is absent.
- A foreign trait default is available when the trait interface and the local-target implementation interface are both loaded.
- Two imported, in-scope traits implementing the same member for one target diagnose ambiguity rather than depending on interface order.
- An imported foreign function is formed against the declaring interface's canonical handle shells and retains the `foreign` unsafe capability when published under qualified or selected spelling.

## Depth

DEPTH 0.64 (MEDIUM). The module isolates canonical interface installation and keeps the main checking walk below its source-size boundary.

## Implementations of own traits

`declareImplementationsOfOwn` installs, for each implementer of this module's own traits that is not already among the imported traits, that implementation in this module's check, with the imported graph's defaults. It is exported.

## Grill Log

- **Q:** Put this logic in the program loader? **A:** No. _Rationale:_ the loader owns files and graphs; installing checker schemes is a type-phase concern. _Rejected:_ checker mutation from [[Compiler Program]].
- **Q:** Merge imported declarations into the local declaration list? **A:** No. _Rationale:_ that would reassign ownership and rerun coherence. _Rejected:_ a synthetic combined module.
- **Q:** Resolve method keys from the final merged basename map? **A:** No; temporarily overlay the interface's own local names while forming it. _Rationale:_ otherwise two modules exporting the same basename overwrite each other's heads. _Rejected:_ insertion-order identity.
- **Q:** Should each consumer collect every interface itself? **A:** No; the collection is the
  graph's, formed once. _Rationale:_ M consumers repeated work as large as the graph and reported a
  dependency's formation mistake once per importer. _Rejected:_ per-consumer folds.
- **Q:** Why consume `interfaceIdentities` from `TypeInterface`? **A:** `TypeInterface` now computes and stores canonical nominal identities during skeleton construction, so `Type.Check.Import` does not re-extract identities from AST declaration lists.
- **Q:** Which implementations does the install cover? **A:** Those of the module's own traits that are not already among the imported traits, from whichever module implements them.

## Referenced by

[[Type Check]] · [[src/Pudu/Type/_MOC]] · [[Type Interface Graph]] · [[Type Check Install]]

## Constructor binding identity (#774)

Consumer selected/qualified value aliases copy the complete canonical binding with aliasName; preserve restriction inheritance and visible-trait filtering.

Resolved Grill Log: identity belongs to the selected binding; schemes remain type-only and ordinary shadows clear constructor roles. See [[Constructor Binding Delivery]].

## Built-in scope isolation (#759)

Expose one closed builtinScope map from the language inventory. Interface
formation overlays local declarations, then exact imports, then built-in names.
Consumer formation overlays exact imports, then built-ins, then the shared graph;
its own declarations are collected last and retain lexical precedence. Canonical
qualified identities and explicit selected imports remain distinct and visible.

Resolved Grill Log: an unrelated module exporting Map must not replace the
built-in Map in Table. Do not remove graph declarations needed for implementation
discovery, invent another type inventory, or mask local/selected declarations.
Preserve shared once-per-graph preparation and immutable consumer overlays.
Prove qualified, selected and reversed-import clients in both evaluators, and
E3001 for a record passed as a built-in map. See [[Builtin Scope Delivery]].
