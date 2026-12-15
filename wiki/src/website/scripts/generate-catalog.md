---
type: script
path: "@root/website/scripts/generate-catalog.sh"
fidelity: Active
tags: [website, generated, documentation]
---
# Website catalogue generator

Builds one deterministic JSON catalogue from every standard-library Pudu source using
`pudu doc --json` and `pudu api --json`, then atomically replaces the runtime data file.

## Interface

`website/scripts/generate-catalog.sh [compiler]`

- `compiler` defaults to `pudu`.
- `PUDU_CATALOG_BATCH_SIZE` bounds how many sources one compiler process reads; the default is 40.

## Contract

- Source paths are sorted and passed in NUL-delimited batches, so a path with a space is one argument
  and the order does not depend on the filesystem.
- Each batch writes `doc-N.json` and `api-N.json`; website/scripts/normalize-catalog merges them,
  rejects a missing pair or a batch built by another compiler version, filters through the public
  API, deduplicates, and sorts.
- The catalogue is written to a temporary file and moved into place only after every batch succeeds,
  so a failed run leaves the previous catalogue intact.
- Batching bounds peak memory: the full library at the default batch size peaked near 1.6 GB, while
  one invocation with every source exhausted an 8 GB machine.

Resolved Grill Log: sort source paths before indexing, batch compiler calls, and never hand-edit
generated declarations. A single all-source invocation was rejected because it made local catalogue
regeneration impossible on a small machine.

## Grill Log

- **Q:** Why are sources passed in batches? **A:** One compiler process reading every source at once was the cost being avoided; batches bound it, defaulting to forty sources.
- **Q:** Does file order depend on the filesystem? **A:** No; source paths are sorted and passed NUL-delimited, so a path with a space is one argument.

## Referenced by

[[website Site]]
