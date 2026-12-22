---
type: script
path: "@root/website/scripts/normalize-catalog.mjs"
fidelity: Active
tags: [website, generated, documentation]
---
# Website catalogue normalizer

Filters documentation through `pudu api --json` (schema 2, [[Cli Api]]; only its `module` and
`name` are read), deduplicates declarations reached through more than one documentation root, sorts
their stable API identity, and adds the website index and language versions. The projection keeps
only fields the server reads: module, kind, name, signature, and documentation. Compiler type trees
and source spans stay in compiler output rather than increasing every website process start. It uses
only the Node standard library.

## Interface

- `normalize-catalog.mjs <docs> <public-api> <target>` normalizes one compiler pair, which is how
  website/scripts/generate-packages builds a package catalogue.
- `normalize-catalog.mjs <batch-directory> <target>` reads paired `doc-N.json` and `api-N.json`
  batches written by website/scripts/generate-catalog.

## Contract

- Batch mode refuses a directory whose document and API batch numbers do not pair exactly, rather
  than silently dropping the unpaired half.
- Every API batch must name the same language version; a mixed run is refused instead of writing a
  catalogue whose version describes only some of its entries.
- An entry marked as not exported is dropped even when an exported declaration shares its name, so a private declaration cannot add a second record to a public name.
- The first complete public record for each module/kind/name/signature identity is kept. Entries the
  public API does not export, and entries missing a module, kind, or name, are omitted.
- The result is sorted by module, name, kind, and signature, so reordering batches cannot reorder the
  catalogue.

Resolved Grill Log: retain the first complete public record for each module/kind/name/signature
identity, omit compiler-only metadata, and fail rather than emit a catalogue when the compiler JSON
shape is absent. Rejected: merging batches without checking their versions or their pairing, which
would turn a failed compiler run into a smaller library. [[Catalogue Normalizer Tests]] covers the
merge, both refusals, and the single-pair interface.

## Grill Log

- **Q:** Which compiler fields are kept in the website catalogue? **A:** Only module, kind, name, signature, and documentation; compiler type trees and source spans stay in compiler output.
- **Q:** Which runtime does the normalizer need? **A:** Only the Node standard library.

## Referenced by

[[website Site]]
