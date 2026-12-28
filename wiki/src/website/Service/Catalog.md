---
type: module
path: "@root/website/src/Service/Catalog.pudu"
fidelity: Active
tags: [website, service, catalogue]
aliases: [website Service Catalog]
---
# Website Service Catalog

Reads and validates the generated `pudu doc --json` catalogue, lists modules, and performs exact
module and symbol-family lookup. A family retains every declaration sharing one public module,
kind, and name, including trait declarations and concrete implementations. The outer document must carry schema version `1` and a language version;
the application keeps the language version so pages and diagnostics can identify their source.
`fromEntries` makes a catalogue of entries gathered another way, such as from a release's sources,
and answers `None` for none so an empty reference is never shown as one.

## Compact search index

The compact index is the file the search program and the function read. It is one line per entry, and
the fields of an entry are parted by tabs. The first line names the format, `PUDU-SEARCH-2`, and the
language version the index was built from. A reader checks the header first and refuses the file when
either part differs from what it expects. A tab, carriage return, or line break inside a field is written as a space,
so it cannot split a record.

The reader keeps exactly the fields that ranking and result rendering consume: module, name, kind,
signature, and the first summary line. Each record has exactly five fields; a line with another count,
or a header other than `PUDU-SEARCH-2` with two parts, is `CatalogueInvalid`. A file with a header and
no entries is `CatalogueEmpty`. A malformed header or record is an error, never a silently partial index.
Fields are read by splitting each line once, and the escaped characters are not restored because no
comparison reads them.

## Interface

| Item | Purpose |
| --- | --- |
| `load` | reads the catalogue file and validates it through `parse` |
| `parse` | validates the catalogue document text |
| `fromEntries` | builds a catalogue from entries gathered elsewhere |
| `loadSearch` | reads the compact search file and validates it through `readSearchIndex` |
| `searchIndex` | writes a catalogue as the compact `PUDU-SEARCH-2` text |
| `readSearchIndex` | parses the `PUDU-SEARCH-2` text, one line per entry |
| `moduleEntries` | a module's entries in catalogue order |
| `findAll` | every declaration sharing a module, kind, and name |

Resolved Grill Log: reject an unknown outer schema before reading declarations, skip malformed
individual records only after the outer document is valid, and fail when no usable declarations
remain. Transform and flatten records through array primitives so catalogue startup stays linear.
The compact reader rejects malformed headers or records instead of silently serving a partial index.

## Grill Log

- **Q:** Is an unknown outer schema accepted? **A:** No; it is rejected before any declaration is read, and the outer document must carry schema version 1 and a language version.
- **Q:** Are malformed individual records fatal? **A:** No; they are skipped only after the outer document is valid, and loading fails only when no usable declarations remain.
- **Q:** Frame each compact field with its length? **A:** No; the index is one line per entry with tab-parted fields. _Rationale:_ reading each length-prefixed field re-sliced the whole text, which took 62 s natively against 47 ms for lines. _Rejected:_ length-prefixed fields.

## Referenced by

[[website Site]] · [[website Browser]] · [[website Service Assets]]
