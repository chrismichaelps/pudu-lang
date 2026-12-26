---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Semantic/Resolve/State.hs"
fidelity: Active
subsystem: "[[Semantics]]"
aliases: [Resolve State]
tags: [module, resolution]
---
# Resolve State

## Purpose and interface

Own the invocation-local ResolveState record, Resolver action constructor, pure action instances and initialState. [[Resolve Context]] retains abstract public operations and freezes products. Context owns scope and symbol mechanics; Resolve Ambiguity owns its candidate registry and diagnostic append. The implementation is pure explicit state threading.

## Algorithm and invariants

Preserve existing accumulator order, monotonic symbol IDs, initial root frame, loop stack, scoped canonical/derive flags and reflection imports. A Set of SymbolId records module qualifiers. It starts empty each invocation; IDs remain distinct across nested scopes so discarded declarations cannot mark a later shadow.

## Negative logic and edge cases

No source loading, global state, typing, import projection or diagnostics policy. Scope cleanup and diagnostic ordering remain owned by Context. Existing initial state is preserved field-for-field apart from the empty qualifier set.

## Resolved Grill Log

- **Q:** Grow the context beyond its size boundary? **A:** Extract this cohesive pure state/action responsibility while retaining the abstract facade. No new effect or state ownership is introduced.
- **Q:** Store qualifier spellings? **A:** No; use resolved identities so ordinary shadows and selected exports remain values.

## Grill Log

- **Q:** Are symbol identities reused within one resolution?
  **A:** No. Symbol IDs are monotonic, and the initial root frame is set once in `initialState`, so an identity always names one symbol.
- **Q:** Does this state own diagnostic ordering?
  **A:** No. Scope cleanup and diagnostic ordering stay with the resolve context; this record only holds the invocation's data.

## Referenced by

[[Resolve Context]] · [[src/pudu-cabal|Pudu Package Manifest]] · [[src/Pudu/Semantic/_MOC]]

## Variant namespaces (#766)

Replace stateAmbiguous with empty invocation-local Map Text (Map Text Symbol) candidate storage, keyed by spelling then declaring type. Preserve all other state, symbol IDs and scope mechanics.

Resolved Grill Log: declaration identity is owner-scoped; ambiguity belongs at an unqualified use and respects the selected lexical binding. See [[Variant Namespace Delivery]].

## Imported variant candidates (#775)

Add an empty invocation-local imported-candidate map keyed by SymbolId and suffix path. Resolve Ambiguity is a narrow peer consumer for candidate policy and diagnostic append; Context retains scope mutation, symbol allocation and final sorted products. All other state behavior remains unchanged.

Resolved Grill Log: preserve complete declaring-owner ambiguity at uses across imports, lexical shadows and generated syntax. See [[Imported Variant Delivery]].

Resolved type-head control: imported candidates retain an export-index TypeSpace flag; PathUse preserves C.First.Chosen qualification without admitting ambiguous value fields. Syntactically named member paths preserve head spans. See [[Imported Variant Delivery]].

## Prompt rebinding (#1260)

The state records the names the prompt function has bound so far, so a later statement in that function may bind the same name. Symbol identities stay monotonic: a rebinding allocates a new symbol and the earlier one keeps its identity.

Resolved Grill Log: a rebinding creates a new symbol rather than reusing the old one. _Rationale:_ an identity names one symbol for the whole resolution, and the earlier binding is still read by the initializer that used it. _Rejected:_ mutating the earlier symbol in place.
