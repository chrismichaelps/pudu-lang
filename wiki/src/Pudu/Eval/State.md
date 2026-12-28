---
type: module
path: "@root/src/Pudu/Eval/State.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval State]
---
# Eval State
## Purpose
Hold the types of the evaluation state: `Env`, `Fixed`, `Evaluator`, `Eval`, `Unwind`, `Held`, and `Prepared`, with the Functor, Applicative, and Monad instances of `Evaluator`. [[Eval Env]] keeps the operations on these types and re-exports them, so a reader of the evaluator imports one module.
## Interface
`Env`, `Fixed`, `Evaluator`, `Eval`, `Unwind`, `Held`, `Prepared`, and the instances of `Evaluator`. `settingMethods` replaces the implementations and their member index together, and `membersOf` builds that index. Nothing else is defined here.
## Governance and algorithm
The state is split into two records. `Env` holds only what a call or a block changes: `envFrames`, `envFrameCount`, `envModuleDepth`, `envDepth`, `envScopes`, `envSlots`, `envDropScopes`, `envTemporaryDrops`, and `envFixed`. `Fixed` holds everything a run settles once or changes rarely: methods, variant owners, record field orders, integer kinds, the tally, effect admission, register engine switches, compiled bodies, the resource stores, callback state, and the drop action.

`Fixed` fields are read through functions of the names they always had, such as `envMethods env`, so a reader does not need to know where a field lives. A `Fixed` field is changed only through `changeFixed :: (Fixed -> Fixed) -> Env -> Env`. A new field goes in `Fixed` unless a call or a block changes it.

`Env` and `Fixed` are values, not mutable references. A stop, a captured environment, and a second thread each need the state as it was at their own point, and a value gives that without an undo step.
## Invariants
- Every field of `Env` is one that a call or a block changes. A field that a run sets once stays in `Fixed`.
- `envFixed` is the only path to `Fixed`. Code outside [[Eval Env]] reads a `Fixed` field through its accessor and changes it through `changeFixed`.
- Reading a `Fixed` field never copies the record, and changing one copies `Fixed` once, not `Env`.
## Grill Log
- **Resolved 2026-12-25, refs #1350**
- **Q:** Why two records? **A:** Every change to a record copies all of its fields. A call changes the state several times, and each copy held every field; copying only what changes cut the memory taken by 15,000,000 callback calls from 60.2 GB to 43.2 GB. Only the fields a call changes are copied now.
- **Q:** Why keep the reading names? **A:** Readers do not care where a field lives. The accessor names stay the same, so call sites read as they did.
- **Q:** Why not mutable references for the hot fields? **A:** A stop, a captured environment, and a second thread each need the state as it was. A value gives that with no undo.
## Dependencies
- **Requires:** [[Eval Value]], the types of [[Eval Frame]], [[Pudu Source]], and the resource store modules.
- **Consumed by:** [[Eval Env]], and through it by the evaluator.
## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Eval Env]]

## Carried sums (#1351)

- The `Fixed` record holds `fixedCarriedSums`, the table of carried sums built when variants are installed. See [[Eval Vm Tagged State]].

## Implementations by member and owner (#1369)

`fixedMembers` indexes implementations first by member name and then by owner. A method call therefore looks up two keys in turn and forms no joined key.

Resolved 2026-12-25, refs #1369.

- **Q:** Why index by name, then owner? **A:** The member name is known at the call site, so it is the outer key. _Rejected:_ a joined `owner.member` key.

`Prepared` is a function body ready to run: `preparedLayout` (its slot positions, when it runs on slots), `preparedArity` (the argument count it takes when those can be written straight to its slots, which is `Nothing` for an async body or one with an exclusive parameter), and `preparedCode`. It is stored in `fixedCompiledBodies`, keyed as [[Eval Compile Cache]] describes.
