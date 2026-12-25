---
type: module
path: "@root/website/src/Domain/Article.pudu"
fidelity: Active
tags: [website, domain, article]
aliases: [website Domain Article]
---
# Website Domain Article

The records of a written article. `Source` is an article as it was written: its address without the
opening slash, the file it is kept in, and its text. `Article` is a published article: its address,
file, title, opening sentence, markup body, and its `Section` list for the contents beside it.

`find` returns the article at an address, or nothing. The addresses are unique, which
[[website Service Articles]] checks before publication.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Source` | record | an article as written |
| `Section` | record | one heading an article offers in its contents |
| `Article` | record | one published article |
| `find` | function | the article at an address |

## Invariants

- An address is unique across the published articles.
- `file` names the source a finding refers to, so a reader of a finding finds the text.

## Grill Log

- **Q:** Key articles by file path? **A:** No. _Rationale:_ the reader asks for an address, and two
  files can share one. _Rejected:_ the file path as the key.

Resolved Grill Log: an article is addressed by its path without the extension, and that address is
unique.

## Referenced by

[[website Service Articles]] · [[website Service Docs]] · [[website View Documentation]] · [[src/website/_MOC|Website source]]
