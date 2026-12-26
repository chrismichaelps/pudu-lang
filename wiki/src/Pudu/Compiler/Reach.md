---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Reach.hs"
fidelity: Active
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, compiler, cache, graph]
aliases: [Compiler Reach]
---

# Compiler Reach

## Purpose and interface

Compute, once per program, the modules whose checked product each module's key must cover. The
module exports `Unit(..)` and `observedKeys`.

```text
data Unit = Unit
  { unitAuthored :: !Module
  , unitExpanded :: !Module
  , unitWords :: !(Maybe Words)
  , unitInterface :: !ByteString
  , unitSource :: !ByteString
  }
observedKeys :: ByteString -> Map ModuleName Unit -> Map ModuleName ByteString
```

A `Unit` describes one module. `unitExpanded` is the module after templates and derive requests are
expanded, which may introduce names and imports its text does not hold. `unitWords` holds the words of
its text ([[Compiler Vocabulary]]), or nothing when they are not known, which is read as mentioning
every name. `unitInterface` and `unitSource` are the keys the module contributes. The leading
`ByteString` is the lifecycle settings part, which every key holds, because the settings decide the
diagnostics of a check ([[Lifecycle Settings]]).

## Algorithm and invariants

A module reaches the modules it imports. It also reaches every module that introduces a bare name it
mentions, and it inherits what each module it reaches mentions in turn. Two cases are always reached
by every module: `Std.Index`, whose traits every module sees, and any module that holds an
implementation breaking the ownership rule. A module whose words are unknown reaches the whole
program.

Implementations need no edge of their own. A consumer receives implementations only of traits it
imports, and the ownership rule places each implementation in the module of its trait or its type.

Reach is computed over strongly connected groups. A group's set is the union of its own modules and
of its successors' sets, so modules in one cycle share one set and each group is visited once. Within
a reached set, a module whose expansion or folding reads another module's text ([[Compile-Time Dependency Closure]])
contributes that module's source key. Every other reached module contributes
its interface key, as before.

Reach is unchanged by hosts. A module given an implementation another module asked for (see
[[Derive Graph]]) depends on the program's requests, so the program compiler does not cache it
under these keys ([[Compiler Program]]).

Invariant: a module's observed key changes only when a module it reaches changes its interface key
or its source key, or when the settings change.

## Negative logic and edge cases

No module is reached through a name nobody mentions, and no module is reached only because it is
loaded in the program. A mentioned word that no module introduces adds no edge. A word introduced by
two modules reaches both. Reach never reads files; it works over the units the program already holds.

## Grill Log

- **Q (2026-12-24):** Check each module against only its imports? **A:** No. Bare names are installed
  for the whole program, so a module nobody imports can change what a mentioned name means.
  _Rejected:_ import-only reach, because it changes what a program means.
- **Q (2026-12-24):** Key every module on the whole program? **A:** No. _Rationale:_ a new or edited
  program would then reuse nothing. _Rejected:_ whole-program keys.
- **Q (2026-12-24):** Give each implementation its own edge? **A:** No. _Rationale:_ a consumer receives
  implementations only of traits it imports, and ownership places each implementation with its trait
  or its type, so the trait and type edges already cover it. _Rejected:_ per-implementation edges.
- **Q (2026-12-24):** Traverse from each module separately? **A:** No. Reach is computed once per program
  over strongly connected groups, and each group's set is the union of its successors' sets.
  _Rejected:_ one traversal per module.

## Linkage

Requires [[Compiler Vocabulary]] and [[Compile-Time Dependency Closure]]. Consumed by [[Compiler
Program]] and [[Compiler Cache]].

## Referenced by

[[src/Pudu/Compiler/_MOC]] · [[Compiler Program]] · [[Compiler Cache]]
