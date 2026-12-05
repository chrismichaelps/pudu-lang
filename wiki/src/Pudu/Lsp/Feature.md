---
type: module
path: "@root/src/Pudu/Lsp/Feature.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
tags: [module, medium, tooling, lsp]
aliases: [Lsp Feature]
---

# Lsp Feature

## Purpose

Turn the documentation index into what an editor shows.

## Interface

The exported signatures are the module header's export list.

### Governance

- Positions convert between UTF-16 code units and scalars at the edge, once, so nothing inside the compiler has to know the protocol counts differently from the lexer. A cursor after one emoji reports character 2.
- The narrowest entry covering an offset wins a hover. A declaration's span encloses its members', so the widest match would answer every hover with the same enclosing declaration.
- `symbolAt` maps a declaration or reference span to the resolver's stable symbol identity. `entryForSymbol` then selects only the documentation entry containing that symbol's defining span, so equal spelling under shadowing cannot select another declaration.
- A hover puts the signature first and the prose second: the signature answers "what is this", and a reader who already knows why still wants it without reading past a paragraph.
- The outline is flat. The index records what a module declares; inventing a hierarchy it does not have would nest members under whichever declaration happened to enclose them by offset.
- A hover places one lifecycle line between the signature and the prose, when the declaration is
  annotated. It is the one-line summary of [[Lifecycle Json]], so `since`, `unstable`, `stabilized`,
  `deprecated` and the replacement read in the same words as in the documentation JSON.
- Completion ordering is left to the client, which knows what the reader has typed. The one
  exception is a deprecated item: it carries the protocol's deprecated tag and a `sortText` that
  prefixes its name with `~`. That character sorts after the letters and digits that start every
  current name, so a deprecated item sorts after the current items.
- A completion item always carries a `tags` array. It holds the deprecated tag only for a deprecated
  declaration, and is empty otherwise, so a client never has to distinguish a missing field.

### Linkage

- **Requires:** [[Source Text]], [[Diagnostic Model]], [[Lifecycle Json]], [[Lifecycle Constants]].
- **Consumed by:** [[Language Server]].

## Algorithm

Direct structural recursion over the shape being read or written; no caching and no mutation.

## Negative Logic (Prohibited Paths)

- No compilation, no analysis, and no decision about what a program means.
- No acceptance of input the format does not admit.

## Grill Log

- **Q:** Is matching the word under a cursor sufficient for identity-sensitive features? **A:** No.
  _Rationale:_ lexical shadowing deliberately gives the same spelling multiple symbols. _Rejected:_
  first source-ordered documentation entry with an equal name.

## Referenced by

[[src/Pudu/Lsp/_MOC]] · [[Language Server]] · [[Tooling]]

## Position clamping

Offsets clamp negative lines to the start and lines beyond the document to EOF. UTF-16
positions inside a surrogate pair clamp before that scalar, rather than splitting or moving
beyond it. Resolved Grill Log: malformed direct positions must not produce offsets past EOF.

## Derive index contract (#458)

Strategy declarations show their full headers on hover and in outline detail with the trait symbol category. They are excluded from binding completion lists. Ordinary callable hover rendering remains unchanged.

Resolved Grill Log: [[Doc Index]] metadata is visible for declaration inspection but does not invent a callable or importable binding.
