---
type: module
path: "@root/src/Pudu/Format.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.62
depth_status: MEDIUM
tags: [module, medium, tooling]
aliases: [Format, Formatter]
---

# Format

## Purpose

Render source in the one committed style [[grammar/pudu]] describes, without ever changing what a
program means.

## Interface

```haskell
data FormatResult = FormatResult
  { formatText'       :: !Text
  , formatDiagnostics :: ![Diagnostic]
  , formatChanged     :: !Bool
  }
formatSource :: Source -> FormatResult
formatText   :: Source -> Text
```

### Governance

- **A line's own first token decides its indentation, except where it cannot.** A parameter list
  wrapped onto its own line opens with `(`, which also begins a statement; the line above is what
  separates them, a declaration that named a function and never opened its parameters being no
  statement at all.

- **Lines are never joined or split.** A newline delimits a statement in this language, so moving
  one moves a statement boundary: `a\nb` is two statements and `a b` is a syntax error. A formatter
  that reflowed would be rewriting programs rather than laying them out. Everything the formatter
  *does* change — indentation, spacing inside a line, blank-line runs, the trailing newline — is
  free precisely because none of it can change what the program means.
- The safety property is exact and tested: **the token sequence out is the token sequence in**, same
  kinds, same lexemes, same order. Only whitespace moves.
- Formatting is idempotent. `format(format(x)) == format(x)` is a property, not an aspiration.
- A file that does not lex is returned **byte for byte unchanged**. A formatter that rewrites text
  it could not read is a formatter that loses work.
- Comments are preserved exactly, on the lines they were written. A comment is the one thing in a
  file the compiler never reads, so nothing else would notice if the formatter dropped one.
- Indentation follows brace depth at two spaces a level. A line opening with a closing brace belongs
  to the level it closes. A line opening with something that cannot begin a statement — `=`, `|`,
  a binary operator — continues the line above and is indented one level past it, which is
  what keeps a sum type's variants from landing against the margin. A line opening with `else` is a
  branch sibling of its `if` or `let`, not a continuation, so it stays at the enclosing brace depth
  rather than indenting one level deeper than its own body.
- Runs of blank lines collapse to one. A run is the writer separating two things, and one line says
  that as clearly as four.
- A contiguous run of imports sorts lexically with the standard library first. Each import's own
  leading comments travel with it, because they describe that import and would otherwise attach to
  whichever import sorted into the slot.

### The two adjacencies tokens alone cannot decide

- `name {` is a **record construction** (`User{id: 1}`, tight) or a **block** (`if ready { 1 }`,
  padded), and they are spelled identically at the brace. The decision is made from the shape that
  follows: a record's brace is followed by a field list, and a field name is a *lowercase*
  identifier — which is what separates `Point{x}` shorthand from `{ HalfEven }` yielding a variant.
  A brace closing a control-flow head is never a record, which the grammar already guarantees by
  forbidding a record construction there. An import's selection list is a third case: detached like
  a block, unpadded like a record.
- A control-flow head may contain parentheses of its own, as in `if let Some(found) = value {`.
  Brace classification therefore saves whether it was inside a head when `(` opens and restores
  that state at the matching `)`. Parenthesized record expressions still classify their own braces
  as records, while the brace after the completed pattern condition remains a block.
- `!`, `-`, `&`, `~`, and `*` are **prefix or binary** depending only on what precedes them. An
  operator follows an operand; a prefix follows anything else. `a - b` subtracts, `(-b)` negates;
  `a * b` multiplies, `*handle` reads through a borrow. A prefix takes no space after it.
- `#{` is one attached Set-literal opener for spacing purposes: no space may appear between the two
  tokens, and its braces are unpadded like a record, yielding `#{1, 2}` and `#{}`. They remain two
  tokens, preserving the formatter's token-sequence guarantee. A line beginning with `#` begins an
  expression rather than continuing the statement above it.
- `#{` is one attached Set-literal opener for spacing purposes: no space may appear between the two
  tokens, and its braces are unpadded like a record, yielding `#{1, 2}` and `#{}`. They remain two
  tokens, preserving the formatter's token-sequence guarantee.

Both are decided once per line, before any spacing is, so a closing brace is always spaced like the
brace it closes rather than like whatever token sits beside it.

`endingToken` carries the last token above a line past comments and blank lines. Its kind is what
`Pudu.Format.Spacing` reads to decide whether a line opening with `&-` or `&*` continues an operand.

### Linkage

- **Requires:** [[Lexer]], [[Token]], [[Source Text]], [[Diagnostic Model]], [[src/Pudu/Format/Spacing]].
- **Consumed by:** [[Pudu CLI]].

## Algorithm

Lex, place every token and comment on the line it was written on, group by line, assign indentation
from running brace depth, classify each line's braces and prefix operators in one pass, then join
each line's pieces with the spacing those classifications imply. Import runs are sorted after
layout, where a line is already a unit.

## Negative Logic (Prohibited Paths)

- No parsing, typing, or evaluation. The formatter reads tokens and nothing else, which is what
  bounds how wrong it can be.
- No line reflowing, no token insertion or deletion, no reordering except whole import lines.
- No rewriting of a file that did not lex.

- **A line opening with `..` is a field, not a continuation.** A record written as a change to another
  begins with the spread, and read as a continuation it sat one level deeper than the fields beside
  it — saying the two are not siblings when they are. Idempotence and token preservation both held
  while it was wrong, because neither looks at shape; four places in the standard library carried the
  misalignment.

## Grill Log

- **Q:** Why format from tokens rather than by printing the parsed tree? **A:** Because a tree loses
  comments and because printing one would reflow. _Rationale:_ reflowing is unsafe here — newlines
  are statement boundaries — so the thing a tree-printing formatter is *for* is the thing this
  language cannot allow. _Rejected:_ pretty-printing the AST and re-attaching trivia, which is more
  machinery for a worse guarantee.
- **Q:** Why not preserve the writer's spacing for the ambiguous brace? **A:** It was tried and it
  is wrong too often. _Rationale:_ `fn f() -> Int{a + b}` would keep its tight brace forever because
  the writer once typed it that way, which is exactly what a formatter exists to fix. Deciding from
  the following shape gets every case in the standard library right. _Rejected:_ carrying the
  original gap; asking the parser, which would make the formatter depend on parse success.
- **Q:** Is a hand-flattened `if/else` chain preserved? **A:** No; it becomes the staircase brace
  depth implies. _Rationale:_ that is the style the file is being formatted *into*, and a formatter
  that honoured every local deviation would not be one. _Rejected:_ a width-driven exception.
- **Q:** Why track head state through parentheses instead of special-casing `if let`? **A:** The
  ambiguity belongs to token structure, not one keyword sequence. _Rationale:_ saving and restoring
  the head state handles nested parentheses and any future parenthesized control head without
  teaching the formatter grammar productions. _Rejected:_ an `if let` token-pattern exception.
- **Q:** Why decompose Format into coordinator and Spacing? **A:** Following AGENTS.md file length invariants (<500 lines), extracting token piece definitions, line classification (brace styles, prefix vs binary operators), and whitespace spacing rules into `Pudu.Format.Spacing` separates pure token spacing decisions from line layout and indentation.


## Referenced by

[[src/Pudu/_MOC]] · [[Tooling]] · [[grammar/pudu]] · [[Pudu CLI]]

## Statement lines that open with a prefix operator

Indentation tracks the delimiters still open rather than a count of them. Where statements are
written — at the top of a file or directly inside a block — a line opening with `*`, `-`, or `&` starts
a statement, as the parser reads it: `*count = 0` is an assignment through a reference, not the line
above multiplied. Inside parentheses or brackets the same line is an argument or an item and keeps
the continuation indent it had, so existing formatted sources are unchanged. See
[[ADR-0022-lending-a-place]].

## Standalone `else` lines

A line beginning with `else` (`else {`, `else if ... {`, or `let ... \n else {`) sits at the same
brace depth as its matching `if` or `let` rather than taking a continuation indent.

Resolved Grill Log: `else` opens a sibling branch whose body is indented by `{ ... }`, so adding a
continuation indent put `else {` at the same column as the statements inside its own block.
Rejected: only special-casing `else` after `}`, which would still misindent `let ... \n else {`.
