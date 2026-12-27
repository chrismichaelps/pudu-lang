---
type: moc
tags: [moc]
aliases: [Doc Module Map]
---

# Documentation Module Map

- [[Doc Index]] — what a module declares, with the type the checker inferred for it.
- [[Doc Kind]] — the forms a documented declaration takes, and the facts each form answers.
- [[Doc Kind Spec]] — kind records, template entries, API exports and the built-in catalogue.
- [[Doc Signature]] — the searchable shape of an inferred type.
- [[Doc Query]] — parses a search query into a name or a type shape.
- [[Doc Search]] — ranks index entries against a query.
- [[Doc Json]] — the encoding editors and a search server consume.
- [[Doc Site]] — the self-contained browser projection of an index and its search contract.
- [[Documentation Spec]] — end-to-end index, search, encoding, site, and documentation inheritance
  regression coverage.
- [[Doc Lifecycle Spec]] — lifecycle reaching the index, its JSON, hover and completion.
- [[Json Escape]] — the JSON string escaper shared by documentation and lifecycle encoding.
- [[Lifecycle Json]] — the lifecycle fields and one-line summary both encoders show.

Dependency direction: Signature → Index → Query/Search/Json → Site. Json Escape sits below Doc Json
and Lifecycle Json, so neither encoder imports the other. Nothing here performs IO, and nothing
re-derives a callable type from written syntax. Strategy headers use declaration metadata.

- [[Derive Index Output Gate]] — actual strategy documentation and public visibility.

## Referenced by

[[src/Pudu/_MOC]] · [[Tooling]]
