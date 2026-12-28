---
type: module
path: "@root/lib/Std/Db/Row.pudu"
fidelity: Active
tags: [module, stdlib, database, mapping]
aliases: [Std Db Row]
---
# Std Db Row

## Purpose
Read backend-neutral query results into application values without treating malformed rows,
missing columns, SQL NULL, or wrong storage kinds as interchangeable.

`Column.fromColumn(rows, row, name)` reads one named column through the strict readers, for Str, Int64, Int, Decimal, Float64, Bool, Bytes and `Option[A]` (null as None). `Row.fromRow(rows, row)` reads a record; `derive Row` builds every field through `Column`, honouring `@column("name")`.

## Interface and algorithm
`value` locates a uniquely named column and validates the requested row's width. Duplicate column
names are ambiguous, not first-match wins; callers can alias columns or use `at` by index.
`nullable` distinguishes SQL NULL from a missing column. Typed readers accept the matching Driver.Value variant. A
text cell is read as a whole number, exact decimal, floating-point number or boolean only when the column's native type,
which the server states, is one of that kind: OIDs 20, 21, 23 and 26 for whole numbers; 1700 for decimals; 700 and 701
for floating-point numbers; 16 for truth values. A text cell in any other column is refused as
WrongKind. There is no narrowing and no parsing of text that the server did not type.
`map` applies a caller-provided mapper in row order, stopping at its first typed failure.
`one` and `optional` enforce result cardinality before invoking their mapper.

## Resolved Grill Log
- **Q:** Read a missing column as NULL? **A:** No; absence of a column is a structural failure.
- **Q:** Choose the first duplicate column? **A:** No; ambiguous names need SQL aliases or explicit indices.
- **Q:** Guess native types from text? **A:** No. A text cell's kind is taken from the native type the server states for its column, never from the text itself, so the text `42` in a text column stays text. SQLite native cells keep their actual variants, and application parsers make other conversions explicit.
- **Q:** Expose the bad cell in diagnostics? **A:** No; errors carry positions, column names and expected kinds, never database values.

## Declared attributes

Declares `export attribute column(Str)`.

## Grill Log

- **Q:** Accept any column kind for an Int? **A:** No; a whole number that does not fit is WrongKind, as is any other kind.

## Referenced by
[[src/Std/_MOC]] · [[Std Db Driver]] · [[Std App Database]] · [[architecture/STDLIB]]
