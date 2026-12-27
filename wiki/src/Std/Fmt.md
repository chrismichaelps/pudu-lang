---
type: module
path: "@root/lib/Std/Fmt.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.4
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.7
tags: [module, stdlib, medium]
aliases: [Std Fmt]
---

# Std Fmt

## Purpose

Hold the decisions about how a value is shaped — width, fill, alignment, sign, grouping — as a value
that can be named, passed, and reused.

## Interface

25+ exports: the `Align` and `Spec` types, `spec` and its builders (`width`, `filledWith`, `aligned`,
`leftAligned`, `rightAligned`, `centred`, `withSign`, `grouped`), readers (`widthOf`, `fillOf`,
`alignOf`), shaping (`text`, `int`, `zeroPadded`, `hex`, `octal`, `binary`, `radix`, `fixed`,
`list`), `truncated` and `columns`, plus string formatting (`sprint`, `sprintln`, `sprintSep`,
`sprintValues`, `sprintf` supporting `%[flags][width][.precision]<verb>` across `%s`/`%v`/`%q`/`%d`/`%x`/`%X`/`%o`/`%b`/`%f`, `%0`..`%9`, `%%`, and escaped braces, and `kv`).

### Governance

- **No format string, and nothing parsed at run time.** A spec is a value the checker sees, so a
  width that is not a number or an alignment that is not one of the three is a type error rather
  than a line that comes out wrong. This is the constraint [[architecture/STDLIB]] reserved the
  module under.
- A width is a **least** width. Content at least as wide is answered unchanged, because losing
  characters is worse than losing a column. `truncated` is how the other thing is asked for, by name.
- `fixed` takes a **`Decimal`**, never a `Float`. A figure shown to a fixed number of places is
  almost always money or a measurement, and a float cannot hold those exactly.
- Rounding is half away from zero — the rounding a reader does by hand — and never truncation, since
  a figure produced by cutting is wrong by up to a whole place and reads as exact.
- `zeroPadded` keeps the sign in front of its zeros. Filling with `'0'` through `filledWith` would
  answer `00-42`, which is not a number.
- Grouping counts **digits**, not the sign: `-1,234` groups three digits, not the two left after a
  minus was counted.
- The separator for grouping is the caller's. Which mark reads as a thousands separator depends on
  where the reader is, and the language has no opinion about that.
- Every builder answers a new spec and leaves the one it was given alone.

### Linkage

- **Requires:** [[Std Decimal]], [[Std List]], [[Std Text]], [[Std Text Grapheme]].
- **Consumed by:** programs. Pairs with [[Std Out]], which settles how the result is written.

## Algorithm

`text` is the one shaping rule and every other function is stated through it: render the value to
text, then place it within the width. `columns` measures each column from the rows it was given,
since a caller cannot know a width until every row is in hand.

Widths are columns: the text is measured by [[Std Text Grapheme]] `width`, so a wide character takes two and a
combining mark takes none. A filler is written to exactly the columns asked for. A filler of one column is repeated; a
filler of no column is replaced by spaces; a filler of two columns is repeated for the whole pairs, and a space stands
in for the one column left over. `%.Ns` keeps the first N columns of the text through `Grapheme.fitting`.

## Negative Logic (Prohibited Paths)

- No format-string interpretation, here or anywhere in `Std`.
- No truncation from a width; only from `truncated`, which says so in its name.
- No `Float` in `fixed`, which would make an exact-looking figure inexact.
- No sign counted as a digit when grouping, and none placed after padding.
- No writing: shaping answers text, and [[Std Out]] writes it. Keeping them apart is what lets each
  be checked by comparing values.

## Edge Cases

- A width of zero or less shapes nothing; content wider than the width is unchanged.
- A centred odd remainder goes right, so a column of centred values has a straight left edge.
- `truncated` never answers wider than asked, and a width too small for the marker answers the
  marker cut to that width.
- `truncated` cuts between the characters a reader sees, so an accent or a joined emoji is never left half written.
  Before a wide character the answer can be one column short of the limit, since that character is kept whole or left out.
- `%.Ns` on text keeps N columns, cut between clusters in the same way as `truncated`.
- A base outside two to sixteen answers the number in ten rather than inventing digits.
- `columns` pads a short row with empty cells rather than refusing it.
- `fixed` asked for more places than the value carries pads with zeros, so a column lines up on its
  point.

## Laws

Shaping keeps the laws below. Length counts columns, as [[Std Text Grapheme]] measures them. Placement takes a body
`b`, a least width `w`, a fill `f`, and an alignment `a`. The fixture [[UsesFmtLaws]] checks each law over every body,
every width from 0 to 14, and the edge values of `Int`. It measures the width law with `length()`, so it does not check that law in columns. The exact column width of placed text, wide characters included, is checked by `placed()` in `test-fixtures/stdlib/UsesGrapheme.pudu`, which compares `Grapheme.width` of the result with the larger of the width and the text's columns.

### Placement

| Law | Statement |
|---|---|
| Identity | A width of 0 leaves `b` unchanged. |
| Width | The columns of the result are the larger of `w` and the columns of `b`. |
| Preservation | Only fills stand around `b`. Removing the fill gives `b` back, when `b` has no fill character at either end. A fill character at an end of `b` is removed with the fill. |
| Exact width | Placed text takes exactly the larger of `w` and the columns of `b`, for a fill of no column, of one column, and of two columns. |
| Idempotence | Placing twice in `w` is placing once in `w`. |
| Composition | Left or right only: placing in `w` and then in `v` is placing in the larger of the two. Centring does not compose. `a` centred in 4 and then in 5 has one fill before it, while `a` centred in 5 has two. |

### Numerals

| Law | Statement |
|---|---|
| Totality | Every `Int`, the least included, has a body. |
| Grouping | Removing the separator gives the numeral back. |
| Zeros | Zeros between the sign and the digits do not change the number. |

The limit of the numeral laws is that a digit used as fill makes `4` and `40` read alike. Filled
with `0` on the right to a width of three, both are `400`. Use `zeroPadded` for zeros.

## Depth

DEPTH 0.40 (MEDIUM). One placement rule, and renderings that all feed it.

## Grill Log

- **Q:** Why not a format string, when every reader knows one? **A:** Because it is a second
  language inside a literal that the compiler cannot check, which is the same reason
  [[architecture/STDLIB]] defers a regular-expression engine. _Rationale:_ a wrong spec becomes a
  type error rather than a line that comes out wrong at run time; the cost is keystrokes and the
  gain is that the checker reads it. _Rejected:_ an escape hatch taking a format string, which
  becomes the form everyone reaches for and makes the typed one decorative.
- **Q:** Why does a width not truncate? **A:** Because a column is a presentation choice and the
  characters are the data. _Rationale:_ silently dropping the end of an identifier to fit a column
  is a bug that looks like a layout; asking for it by name means the caller decided. _Rejected:_ a
  width that cuts, which is what most padding helpers do and what makes them unsafe to reuse.
- **Q:** Why does `fixed` refuse `Float`? **A:** Because the shape it produces claims an exactness a
  float does not have. _Rationale:_ two places is what money is written to, and a float that renders
  as `0.30` after three additions of `0.10` is the error [[Std Decimal]] exists to prevent —
  admitting the type here would reintroduce it at the last step. _Rejected:_ a `Float` overload, on
  the grounds that a caller with a float wants a `Decimal` and should be made to say so.
- **Q:** Why is this separate from [[Std Out]] rather than part of it? **A:** Because one decides
  what a value looks like and the other where it goes, and programs mix them freely — a shaped value
  is as likely to end up in a file, a message, or another string as on a stream. _Rationale:_ keeping
  them apart also keeps both checkable by comparing values. _Rejected:_ one module carrying both.
- **Q:** Does an interpolation take a shape after a colon? **A:** No. An interpolation holds one
  expression. A shape is a value and shaping is a function, so `"{Fmt.int(&column, n)}"` already
  says it. _Rationale:_ the expression alone is the whole notation, and the checker reads it like
  any other call. _Rejected:_ a notation after a colon, which would be a second language inside a
  literal; a colon followed by a spec, which is application written backwards. Resolved 2026-12-25.

## Referenced by

[[src/Std/_MOC]] · [[architecture/STDLIB]] · [[Std Out]]

## Resolved Grill Log: one-pass `sprintf` (#1061)

- **Q:** How does `sprintf` pick the behaviour for a verb? **A:** From a const table keyed by the verb character, holding the prebuilt formatter for each kind; the format string is walked once and the output built in that single pass, with the same output as the earlier verb-by-verb rewrite. Kinds dispatch through the table, never through a chain of comparisons.

## Resolved Grill Log: digits of the least `Int` (2026-12-25)

- **Q:** Why are the digits taken without negating the number? **A:** Because the least `Int` has no
  positive counterpart, so negating it overflows. Signed and radix output take the digits from the
  text, or from the non-positive side of the number, so every `Int` has digits. _Rationale:_ the
  output for every other value is the same, and the least value no longer breaks the grouping or
  radix laws. _Rejected:_ a wider intermediate type, which moves the overflow to a larger value
  rather than removing it, and refusing the least number, which would make a total function
  partial for one input.
