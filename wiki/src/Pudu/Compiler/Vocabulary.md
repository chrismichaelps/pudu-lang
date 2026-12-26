---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Vocabulary.hs"
fidelity: Active
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, compiler, cache, graph]
aliases: [Compiler Vocabulary]
---

# Compiler Vocabulary

## Purpose and interface

Name the words a module's text holds, so that [[Compiler Reach]] can tell which modules a check
could observe. The module exports `Words`, `wordsOf`, `foldWords`, `introducedBy` and `impliedWords`.

```text
newtype Words = Words ByteString
wordsOf :: [Token] -> Words
foldWords :: (Int -> a -> a) -> a -> Words -> a
introducedBy :: Module -> [Int]
impliedWords :: [Int]
```

`wordsOf` returns every identifier a module's tokens hold, including identifiers inside string
literals and interpolations, and not identifiers inside comments. The result is kept as the ascending
hashes of those identifiers, eight bytes each. `foldWords` visits every hash in that order without
building a list. `introducedBy` returns the hashes of the bare names a module introduces: the types
and their variants, the traits and their members, the attributes, and the names a foreign block binds.
A module's own name is not introduced, because a qualifier means a module only where that module is
imported. Functions and values are not introduced this way. `impliedWords`
holds the names the checker looks up without their being written in source, `index` and `setIndex`.

## Algorithm and invariants

A word is a hash of an identifier. Two different identifiers with one hash can only cause an extra
re-check of a module, never a wrong reuse. Every name a check looks up is either a word of the
module's text or a word in `impliedWords`, so a module's words cover what its check can read from
other modules' bare names.

## Negative logic and edge cases

Comment text is not a word, because checking does not read comments. A string literal that happens
to contain a type name is a word, which only adds a re-check. No word is taken from file names,
timestamps or the output of another module.

## Grill Log

- **Q (2026-12-24):** Keep identifiers inside string literals and interpolations? **A:** Yes. An
  interpolation can name a bare name, and a larger word set can only add re-checks. _Rejected:_
  taking only identifier tokens outside literals, which would miss interpolated names.
- **Q (2026-12-24):** Store words as hashes or as names? **A:** Hashes, sorted. _Rationale:_ entries
  stay small, and a collision costs one extra re-check. _Rejected:_ storing full names.
- **Q (2026-12-24):** Include words from comments? **A:** No. _Rationale:_ checking never reads a
  comment, so a comment edit must not re-check anything. _Rejected:_ scanning comment text.
- **Q (2026-12-24):** Add implied names to every module? **A:** Only the two the checker looks up
  without source mention, `index` and `setIndex`. _Rationale:_ these are the only names read without
  being written. _Rejected:_ adding every standard name to every module.

## Linkage

Requires [[Syntax Tree]] and [[Syntax Name]]. Consumed by [[Compiler Cache]] and [[Compiler Reach]].

## Referenced by

[[src/Pudu/Compiler/_MOC]] · [[Compiler Cache]] · [[Compiler Reach]]
