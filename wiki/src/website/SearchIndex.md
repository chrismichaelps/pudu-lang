---
type: module
path: "@root/website/src/SearchIndex.pudu"
fidelity: Active
tags: [website, search, build]
aliases: [website Search Index]
---
# Website Search Index

Builds the compact dynamic-search catalogue from the validated public API catalogue. It writes only
language version, module, declaration name, kind, signature, and summary, escaping record separators
so arbitrary documentation text cannot change the format.

Resolved Grill Log: this is a derived deployment artifact, never a second API source. Generation must
round-trip every searchable entry and fail before deployment when writing the index fails.

## Grill Log

- **Q:** Is the search catalogue a second source of API data? **A:** No; it is a derived artifact built from the validated public API catalogue, and generation fails before deployment if any entry does not round-trip.
- **Q:** How are separators in documentation text kept from changing the format? **A:** Record separators are escaped, so arbitrary text cannot alter the record layout.

## Referenced by

[[website Site]]
