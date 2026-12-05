---
type: module
path: "@root/website/scripts/catalog.test.mjs"
fidelity: Active
tags: [module, test, website, catalogue]
aliases: [Catalogue Normalizer Tests]
---
# Catalogue Normalizer Tests

## Purpose and interface

`node --test website/scripts/catalog.test.mjs` runs the batch merge and refusal contract of
[[website/scripts/normalize-catalog]] without invoking the compiler. The test builds small
`doc-N.json` and `api-N.json` fixtures in a temporary directory.

## Contract

- Two batches merge by module, kind, name, and signature; a declaration the public API does not
  export is omitted, and a duplicate keeps the first complete record.
- Entries sort by module, name, kind, and signature; `since` and `stability` survive the projection.
- Batches that name different language versions are refused, and a document batch without its API
  pair is refused rather than silently dropped.
- The single-pair interface still serves package catalogues built by
  [[website/scripts/generate-packages]].

## Grill Log

- **Q:** Test the generator end to end? **A:** No. _Rationale:_ the compiler batch is slow and
  environment-dependent, while the merge is the new logic and its inputs are ordinary JSON. The
  generator itself was verified once against the full library and reproduced the catalogue byte for
  byte. _Rejected:_ a CI test that compiles every standard-library source.
- **Q:** Test only the happy path? **A:** No. _Rationale:_ an unpaired or mixed-version batch would
  silently shrink the catalogue, which is the failure this merge can introduce.

## Referenced by

[[website/scripts/normalize-catalog]] · [[website/scripts/generate-catalog]] ·
[[Pudu Continuous Verification]] · [[src/website/_MOC]]
