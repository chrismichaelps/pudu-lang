---
type: module
path: "@root/lib/Std/Text/Normal.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, text, unicode]
aliases: [Std Text Normal]
---

# Std Text Normal

## Purpose and interface

Puts text in one of the four normal forms and removes differences of case, so that texts can be compared, searched or
used as keys by their characters. `@since("0.1.6")`.

- `nfc(text: Str) -> Str`, the text with marks joined to their letters where one character stands for both.
- `nfd(text: Str) -> Str`, the text with every character taken apart into a letter and its marks, the marks in canonical
  order.
- `nfkc(text: Str) -> Str`, as `nfc`, with characters that differ only in width, style or position replaced by the plain
  ones.
- `nfkd(text: Str) -> Str`, as `nfd`, with the replacements of `nfkc`.
- `folded(text: Str) -> Str`, the text with every difference of case removed. Each character with case folding is replaced
  by its folded spelling, and a letter may become two characters.
- `sameFolded(left: Str, right: Str) -> Bool`, whether two texts are the same once case and the spelling of each
  character are set aside.

The tables are in [[Std Text Normal Table]], which [[Unicode Tables]] writes from the Unicode database.

## Semantics

- A text whose every character is ASCII is its own `nfd`, `nfkd`, and `nfc` and `nfkc` form, so none of these walks the
  tables for it. `folded` of an ASCII text is its lower case.
- `nfc` returns the text unchanged when every character is below `768` (U+0300), the first combining mark. Any other
  text is taken apart and joined again.
- Taking apart replaces each character by its canonical decomposition, or by its compatibility decomposition for the
  `nfkd` and `nfkc` forms, and expands each Hangul syllable into its lead, vowel and tail by arithmetic. Each run of marks
  is then sorted by combining class, with a stable insertion sort, so marks of one class keep their order.
- Joining composes a character with the letter before it when a table pair lists both. The pair is tried only when the
  letter is the last character written, or when the character written last has a lower combining class than the
  character being joined. Two Hangul jamo and a syllable with a tail compose by arithmetic.
- The characters that are excluded from composition (full composition exclusion) are not in the pair table, so they
  stay decomposed in `nfc`.
- `sameFolded` is true when the two texts are equal, or when the `nfd` of each, folded and taken apart again, is equal.
  It compares the canonical decomposition only, not the compatibility one, so a width difference counts.

## Representation

Each table is three byte texts, in the form described in [[Std Text Normal Table]]. Each character's list is found in two
steps from its code: a block of 128 characters gives where its places are, and a place gives where the list is. A list
holds its length followed by its numbers. A character with no entry has place `0`, the empty list.

Characters from `196608` (U+30000) upward are never in a table, so their place is `0` without a read.

## Invariants

- Every form is idempotent: applying a form twice gives the same text as applying it once.
- Joining after taking apart gives the joined form: `nfc(nfd(text))` equals `nfc(text)`, `nfd(nfc(text))` equals `nfd(text)`,
  and the compatibility pair holds in the same way.
- The tables are the output of [[Unicode Tables]] for one version of the data. The version is in
  [[Std Text Normal Table]] as `VERSION`.
- The functions read the tables and nothing else. No function writes or calls out.

## Failures and negative logic

- A text with a code point the tables do not hold passes through unchanged. Such a code point has no decomposition
  and no fold.
- A digit read outside the bytes of a table gives `0`, so a short table yields an empty list, not a fault.

## Dependencies and consumers

Requires [[Std Text Normal Table]]. Its tables are declared as module constants, and only the functions above read them.

## Examples

```
Normal.nfc("e\u{301}") == "\u{e9}"           // true
Normal.nfd("\u{e9}") == "e\u{301}"           // true
Normal.nfkc("\u{ff21}\u{fb01}")              // "Afi"
Normal.folded("Stra\u{df}e")                 // "strasse"
Normal.sameFolded("STRASSE", "stra\u{df}e")  // true
```

## Resolved Grill Log

Resolved 2026-12-25, refs #1386.

- **Q:** Why are the tables byte texts that are read by digit? **A:** Each table is one byte text in the module, and a
  function reads the digits it needs at the position it computes. The module is then ordinary source that `check` can
  compare as text.
- **Q:** Why are Hangul syllables computed rather than listed? **A:** The syllables follow from the position of a lead,
  a vowel and a tail. The generator leaves them out and asserts that no table entry falls in the syllable range.
- **Q:** Why does `sameFolded` compare the canonical decomposition only? **A:** The code runs `nfd` on each text before and
  after folding, so a width or ligature difference that only the compatibility forms remove is kept as a difference.

## Referenced by

[[Std Text]] · [[src/Std/_MOC]] · [[architecture/STDLIB]]
