---
type: module
path: "@root/src/Pudu/Type/Interface/Graph.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.78
depth_status: DEEP
coupling: 5.0
interface_stability: 0.7
tags: [module, deep, performance]
aliases: [Type Interface Graph]
---

# Type Interface Graph

## Purpose

Prepare everything about a module graph's [[Type Interface]]s that does not depend on which module
is being checked — once per graph — and project each consumer's view of it as a small overlay.

## Interface

```haskell
data InterfaceGraph            -- abstract; Eq/Show by its interfaces
prepareInterfaces :: Map ModuleName TypeInterface -> InterfaceGraph
emptyInterfaceGraph :: InterfaceGraph
graphInterfaces :: InterfaceGraph -> Map ModuleName TypeInterface
graphOrder :: InterfaceGraph -> [ModuleName]
graphDeclared :: InterfaceGraph -> DeclaredTypes
graphDerived :: InterfaceGraph -> Map NominalId (Set ModuleName)
graphInstalled :: InterfaceGraph -> InstalledNames

data ImportTypes = ImportTypes
  { importedInterfaces :: ![TypeInterface]   -- every interface but the consumer's, name order
  , importedNames :: !(Map Text NominalId)
  , importedValues :: !(Map Text Text)
  , importedTraits :: !(Set NominalId)
  , importedQualifiers :: !(Set Text)
  , importedModules :: !(Set ModuleName)
  , importedGraph :: !InterfaceGraph
  , importedConsumer :: !(Maybe ModuleName)
  }
importsFor :: InterfaceGraph -> Module -> ImportTypes
consumerIdentities, consumerTraits, consumerDefaults, consumerNames, contributesTo
```

## Governance

- **Prepared once per graph:** dependency order, exported identities, each interface's formation
  names, reverse import edges, the program's trait table and defaults, the collected declarations of
  every interface, the installed consumer-independent names, and the traits each interface
  implements. The derived traits of each type ([[Type Interface Derived]]) are kept lazily as `graphDerived`. [[Compiler Program]] prepares one graph per compile; every module checks against it.
- **Collected declarations include the consumer's own interface.** The consumer collects its own
  declarations again on top, replacing each interface record under the same key, so inclusion is
  unobservable while exclusion would make the collection consumer-dependent.
- **Installed names** (the language's constructors, then each interface's constructors, trait
  members, and foreign functions, in module-name order) are a persistent map a consumer starts from
  and pays only for what it adds. The next free type variable travels with them.
- **Consumer overlays stay exact:** identities, trait table, and defaults exclude the consumer's own
  interface; an interface that imports the consumer (only inside a cycle) forms its names without
  the consumer's, as when each consumer prepared its own view.
- **An interface contributes to a consumer only** when the consumer imports it, it imports the
  consumer, or it implements a trait the consumer can see; the rest are passed over unread.
- Diagnostics raised while forming another module's declarations belong to that module and are
  reported once, when it is checked.
- Prepared facts are lazy, so a graph that fails before typing never forms them, and are discarded
  with the compile, so independent invocations never share state.

## Linkage

- **Requires:** [[Type Interface]], [[Type Interface Derived]], [[Type Env]], [[Type Formation]], [[Type Check Install]],
  [[Type Check Prelude]], [[Syntax Tree]], [[Syntax Name]], [[Type Value]].
- **Consumed by:** [[Compiler]], [[Compiler Program]], [[Type Check]], [[Type Check Import]],
  [[Type Boundary]].

## Algorithm

Order interfaces depth-first in module-name order so each follows what it imports. Compute each
interface's names from its own declarations and the exported identities of its imports. Fold
`collectDeclaredFrom` over the ordered interfaces once. Install builtins and every interface's
shared declarations in one checker run and snapshot the frame, restrictions, and next variable.
Form each implementation's trait head once. For a consumer, project its import pieces (left-biased
in import order), and derive exclusion overlays on demand.

## Negative Logic (Prohibited Paths)

- No per-consumer dependency search, trait-table union, default union, or interface collection.
- No sharing of unification state or unresolved checker variables across consumers.
- No persistence across invocations; no filesystem access.

## Edge Cases

- A cycle whose records name each other's types collects canonical identities on both sides.
- A dependency's formation mistake is reported once, not once per importer.
- Two modules sharing a bare constructor name resolve by module-name order, as before.

## Measurement

Optimized build, same host. `bench/graph.mjs` sparse graphs (best of three):

| Modules | Before | After |
|---:|---:|---:|
| 25 | 73.5ms, 84.0MB | 46.3ms, 28.7MB |
| 50 | 182.6ms, 253.6MB | 62.0ms, 56.7MB |
| 100 | 548.0ms, 871.5MB | 97.0ms, 113.9MB |
| 200 | 2917.8ms, 3281.4MB | 196.2ms, 231.3MB |

Allocation now doubles with the module count (x2.0 per doubling, from x3.0–x3.8).

## Bare name of an import (#1497)

In `importOne`, a whole-module import binds its qualifier as a name. When the module exports a type of that very name, the bare qualifier stands for that type, unless the language has a built-in type of the name. Before, a bare record `Sink{...}` under `import A.Pipe as Sink` could take the type of any loaded module that declares a `Sink`. Now it takes the type of the module imported under that name, so a type added to another module cannot change the meaning of an import.

Resolved Grill Log: the bare name follows the import that spells it, not the first loaded module that declares a type of that name. _Rationale:_ a package that imports its own `Sink` must keep it when another loaded module also declares one. _Rejected:_ resolving the bare name by the first loaded module declaring that type name. Evidence: [[src/test-fixtures/barename/Main]].

## Implementers of traits

`implementersOf` returns the imported interfaces whose module implements any trait in a given set, whichever module imports which. `graphDefaults` is exported beside it.

## Grill Log

- **Q:** Must a module import `Std.Index` to write `grid[i, j]`? **A:** No; `operatorTraits` adds `Std.Index.Index` and `Std.Index.IndexMut` to every module's visible traits, because operator syntax cannot depend on an import. No other trait is visible this way (#534).

- **Q:** Share raw checker state across consumers? **A:** No; share only closed products — formed
  declarations and a snapshot of installed schemes whose next-variable counter is carried forward.
  _Rejected:_ sharing substitutions or live checker states.
- **Q:** Exclude the consumer from the shared collection? **A:** No; its local collection replaces
  every key it contributes. _Rejected:_ per-consumer suffix folds, which keep the quadratic cost.
- **Q:** Restrict implementations to direct imports to save work? **A:** No; global implementation
  discovery is required. The skip is exact: an interface implementing no visible trait installs
  nothing. _Rejected:_ import-scoped implementation tables.
- **Q:** Where does installation code live? **A:** [[Type Check Install]], below both this module
  and [[Type Check Import]], so preparation and consumers share one definition without a cycle.
- **Q:** Whose interfaces does `implementersOf` return? **A:** Any imported interface whose module implements one of the given traits.

## Resolved Grill Log for #876

Index callback token names in the declaring module's local identities.
The shared installation pass publishes the qualified registration value
through the existing interface value path.

## Lifecycle settings (#1084)

`ImportTypes.importedLifecycle :: LifecycleSettings` carries the unstable features the consumer's package accepts and the release it targets, read by [[Lifecycle Settings]]. `importsFor` leaves it as `noSettings`; [[Compiler]] fills it from `contextLifecycle` for each module, so the settings are the same for every module of one program.

Resolved Grill Log (#1277): imports carry the prompt's entry function name, set only when the compile context names one. _Rationale:_ the name reaches the checker through the record that already carries lifecycle settings. _Rejected:_ a separate checker parameter.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Interface]] · [[Type Check Import]] · [[Type Check Install]] ·
[[Compiler Program]] · [[2026-09-21-interface-graph]] · [[Type Interface Derived]]

## Constructor binding identity (#774)

Installed graph snapshots preserve NameBinding roles alongside schemes; consumer alias overlays copy those immutable bindings without sharing live inference state.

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
