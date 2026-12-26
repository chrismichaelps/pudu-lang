---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Syntax/Provenance.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, cache, derive]
aliases: [Syntax Cache Provenance]
---

# Syntax Cache Provenance

## Purpose and interface

`cacheableSpan :: Source -> Span -> Bool` checks one fact key.
`cacheableModule :: Source -> Module -> Bool` verifies every syntax span belongs
to the supplied authored snapshot, and that a generated origin is present only when its definition
and request are among the sources listed as guests; otherwise it is refused. The compiler
cache uses this before storing a tree with deferred declarations or bodies.

## Algorithm

A private generic structural fold visits all AST fields; primitive values and
paths hold no spans, Located checks its own span and value, Span compares actual
snapshot identity and origin. Lists, Maybe and NonEmpty traverse their members.
Explicit instance registration covers every syntax product, so adding a new field
to a registered AST constructor extends the walk without a permissive expression
catch-all. The walk short-circuits on the first unsupported origin.

## Edge cases and negative logic

A generated span inside an otherwise authored function body refuses the entire
entry before lazy encoding. Foreign same-name snapshots also refuse. Ordinary
products retain existing serialization and deferred-read behavior. No textual
byte scanning, source-name identity, decoder exception or whole-tree generic Eq.

## Grill Log

- **Q:** Rely only on a Span decoder miss? **A:** No; deferred declarations may
  expose the invalid span only after a successful cache lookup. _Rationale:_ an
  unsupported generated product must never become a latent body-decoding fault.
  _Rejected:_ scanning encoded bytes for a marker or forcing all warm reads.

## Resolved Grill Log for #876

- **Q:** What enters the authored-snapshot check for a callback? **A:** The
  callback, its parameters, result and fallback all participate in the
  existing structural span walk. The context position is located even when
  it has no name or type.

## Referenced by

[[Compiler Cache]] · [[Syntax Tree]] · [[src/Pudu/Frontend/Syntax/_MOC]]

## Resolved Grill Log for foreign syntax cache

Visit every located foreign group, class and extent field before writing a deferred product.

## Resolved Grill Log for Objective-C delegates

Provenance has instances for delegate syntax, so diagnostics on a delegate declaration point at its located members.

## Sources and guests (#1349)

- `cacheableModule` and `cacheableSpan` take `Sources`. `cacheableDeclarations` is added for the declarations of a module that holds implementations other modules asked for.
- A span is storable when it lies in the module's own source or, for a module stored with guests, in one of them. A generated span is storable only when that module has guests and both its definition and its request lie in the module's own source or one of the guests.
- This changes the earlier rule that a stored module holds no generated span: a module stored with guests may hold one whose anchors are among them.
