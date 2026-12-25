---
type: module
path: "@root/website/src/Domain/Kinds.pudu"
fidelity: Active
tags: [website, domain, api, kinds]
aliases: [website Domain Kinds]
---
# Website Domain Kinds

Holds the declaration kinds the site knows, in one table. A kind is the word a row names its
declaration by: `fn`, `type`, `template`, `trait`, `const`, `macro`, `derive`, `foreign`, or
`attribute`. A method names its owner in the kind, as `fn (Array)`; `base` removes the owner so the
kind is compared as one word.

## Interface

```pudu
export const MARKS: Map[Str, Str]   // kind to the mark its rows carry
export fn base(kind: Str) -> Str    // the kind without the owner: `fn (Array)` is `fn`
export fn known(kind: Str) -> Bool  // true for exactly the kinds in MARKS
export fn mark(kind: Str) -> Str    // the mark for a kind, from MARKS
```

`MARKS` is the only list. `known` compares the whole word without case, and `mark` reads the table
after `base`, so an owner never changes the mark of a method.

## Consumers

- [[website Domain Search]] accepts a `kind:` filter exactly when `known` holds for the word.
- [[website View Packages Catalog]] and [[website View Packages Reference]] draw the mark on each result and declaration row through `mark`.
- [[website View Packages Suggest]] draws the mark on each suggestion through `mark`.
- [[website Domain Declarations]] assigns each declaration its kind, from the `export` form it reads.

## Grill Log

- **Q:** Why one table? **A:** The search filter, the row marks and the source reader each kept a
  list, and a new kind was missing from all three. _Rationale:_ with one table a kind is added in one
  place and every consumer reads it. _Rejected:_ accepting any word after `kind:`, because a
  misspelt filter must stay an ordinary search word rather than silently match nothing.

- **Q:** Why are the package marks and the library letters separate tables? **A:** They are different drawings for two views: the package marks are the symbols on search results and reference rows, and the library letters are the one-letter marks of [[website Domain Declaration]] on the library tree. The `kind:` filter words come from this table alone. _Rationale:_ each view keeps its own drawing, and the filter has one list of words. _Dated:_ 2026-12-24.

## Referenced by

[[website Site]]
