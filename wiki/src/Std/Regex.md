---
type: module
path: "@root/lib/Std/Regex.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, regex, text]
aliases: [Std Regex]
---
# Std Regex
## Purpose
Compile and run regular expressions over text, with the bounds a pattern written by someone else
needs.
## Interface
Exports `Regex`, `Match`, `RegexError`, `compile`, `unmatchable`, `stepLimit`, `search`, `find`,
`isMatch`, `isExact`, `findAll`, `capture`, `replaceFirst`, `replaceAll`, `replaceAllWith`, `split`,
`escape`, and `explain`.
## Governance and algorithm
A pattern is compiled once into a flat program with relative jumps, and a search runs it with its own
resume stack rather than the call stack, so how deeply a pattern nests does not decide how much stack
a match costs. Positions are character offsets.

Two bounds keep a hostile pattern from stopping a program. A search runs at most `stepLimit`
instructions: `search` reports `StepLimit`, and `find` and `isMatch` answer no match, the safe
direction for a filter. Compiling recurses through its readers once per open group, so a group that
would nest more than 256 levels deep answers `TooDeep` at its opening bracket instead of exhausting
the evaluator's call limit. A bounded repetition is written out, capped at 1,000 optional copies.
`findAll` makes one kernel call that answers the slots of every non-overlapping match, and walks them
by `(groups + 1) * 2`. `matchOf` takes a base offset into that array. `count` reads the same kernel
with no groups, so its result is the slot count divided by two. An empty match moves the next search
one character on.
A repeat count whose digits spell more than an `Int` holds is `BadRepeat` at its brace, checked before
each multiplication, rather than an overflow that stops the program.
`UnknownEscape` carries the position of the backslash in the pattern.
## Grill Log
- **Q:** Walk the pattern as a tree while matching? **A:** No. _Rationale:_ the call stack would then
  depend on the pattern. _Accepted:_ a flat program with its own resume stack.
- **Q:** Bound a search by time? **A:** No. _Rationale:_ the same input must decide the same way on
  every machine. _Accepted:_ a step count.
- **Q:** Let group nesting recurse until the evaluator's call limit? **A:** No. _Rationale:_ that
  limit stops the whole program, and patterns come from configuration and forms. _Accepted:_ a
  256-level bound answered as `TooDeep`.
- **Q:** Why does findAll make one kernel call? **A:** One call per match re-read the whole subject each time, so the work grew with matches times subject length; the find-all kernel decodes the subject and allocates its tables once and runs every search over them.
## Referenced by
[[src/Std/_MOC]] · [[Std Glob]] · [[architecture/STDLIB]]
