---
date: 2026-12-04
topic: cli-search-build-json
to_role: Reviewer
status: READY
tags: [handoff, cli, tooling, website]
---

# Handoff — `pudu search` guard, `pudu build --json`, and catalogue batching

Role: Implementer. Owned files: `packages/pudu/v0.1/app/Main.hs`,
`packages/pudu/v0.1/src/Pudu/Cli/Progress.hs`, `packages/pudu/v0.1/src/Pudu/Cli/Publish.hs`,
`test/build-json.mjs`, `test/runtime-pack.mjs`, `test/package-registry.py`, `test/gates.sh`,
`.github/workflows/ci.yml`, `website/scripts/generate-catalog.sh`,
`website/scripts/normalize-catalog.mjs`, `website/scripts/catalog.test.mjs`,
`website/src/Domain/Library.pudu`, `website/data/api.json`, `website/docs/25-tooling.md`,
`website/README.md`, and the wiki pages named by [[Pudu CLI]], [[Pudu CLI Progress]],
[[Pudu CLI Publish]], [[Build JSON Gate]], [[Catalogue Normalizer Tests]], and
[[website/scripts/generate-catalog]].

The worktree is `pudu-regex-mobile`. The change was larger than one reviewable pull request, so it
was split into three independent slices, each branched from `origin/dev` at `a7913ecd8`:

| Slice | Issue | Branch | Pull request |
| --- | --- | --- | --- |
| The `pudu search` usage guard | #1121 | `fix/1121-search-usage-guard` | #1122 |
| The one-document `pudu build --json` | #1120 | `fix/1120-build-json-contract` | #1123 |
| The batched catalogue generator | #1119 | `fix/1119-catalogue-batches` | #1124 |

## What changed

- `pudu search` with no argument is refused in the dispatcher before any branch can reach the
  network, and [[Pudu CLI Publish]] refuses an empty or whitespace-only word list again, so
  `pudu search ""` cannot become a topic-only GitHub search.
- `pudu build --json` writes exactly one JSON document on standard output for every artifact: a
  bundle, a `--runtime` bundle, a host runtime-pack build, a native executable, a static library,
  and an application. Live progress is suppressed, warnings and diagnostics go to standard error,
  a failed build writes `status: "error"` with the stages it reached and exits nonzero, and the
  native closing sentence no longer follows the document. Every string in the document is escaped,
  including control characters in a path.
- `website/scripts/generate-catalog.sh` reads the standard library in sorted batches of 40 sources
  (`PUDU_CATALOG_BATCH_SIZE`), and [[website/scripts/normalize-catalog]] merges the batches,
  refusing an unpaired `doc-N`/`api-N` pair or batches from different compiler versions. The
  batched run reproduced the already-generated catalogue byte for byte and peaked near 1.6 GB;
  one invocation over every source exhausted an 8 GB machine.
- The regenerated catalogue carries 6,214 entries, thirteen more than before and none removed: the
  nine `Std.Regex` APIs of #1118, `Std.Mobile.Scroll.applyNested` and `flagsWithNested`, and the
  `Std.Index` traits that no catalogue had described. `Std.Index` now sits with the core values in
  [[website Domain Library]], so the modules index has no `Other` section.

## Evidence

| Gate | Result |
| --- | --- |
| `cabal build exe:pudu` | clean, no warnings |
| `node test/build-json.mjs` | bundle, native, runtime-attached, human, and both failure paths |
| `node test/runtime-pack.mjs` | both host targets with `--json`, an unreachable server's error document |
| `node test/build-bundle.mjs`, `node test/scaffold.mjs` | pass |
| `python3 test/package-registry.py` | pass, including the no-query and empty-query refusals with no request |
| website suites | 8/8, 453 assertions |
| `node --test website/scripts/catalog.test.mjs` | 4/4 |
| `website/scripts/generate-catalog.sh` | 6,214 entries, batched output identical to the unbatched output |

## Review notes

- The compiler reports `0.1.3` and the new `Std.Regex` APIs carry `@since("0.1.4")`, so a project
  created with `pudu init` refuses them until a 0.1.4 compiler ships. The website already accepts
  that mix, and `website/src/Test/Website.pudu` asserts it.
- A semantic or public change needs Language Architect review, and every pull request needs a
  Forensic Guardian wiki-parity review.
- `website/data/api.json` is generated; never hand-edit it.

## Next action

One exact next action: review and merge #1122, #1123, and #1124 against `dev`, in that order.
