---
type: handoff
status: ACTIVE
issue: 1214
aliases: [Wiki Parity]
---

# Wiki Parity

Issue 1214 restores the one-to-one mirror between tracked source files and pages under `wiki/src/`. 744 pages were added for fixtures, website, tests, Std, cbits, examples, android, bench and scripts. Every mirrored page now has a resolved Grill Log, and pages whose named functions or types no longer existed were corrected.

## Parity state

At this commit the parity audit reports:

| Measure | Count |
| --- | --- |
| Tracked source files in scope | 2369 |
| Source files without a mirrored page | 0 |
| Mirrored pages without a Grill Log | 0 |
| Mirrored pages without a Referenced by section | 0 |
| Orphaned mirrored pages | 4 |
| Broken wikilinks across the vault | 79 |

Maps of content now reach every new page. The new maps are [[src/test-fixtures/_MOC|Test Fixtures]], [[src/test/_MOC|Test Suite]], [[src/examples/_MOC|Examples]], [[src/android/_MOC|Android]], [[src/bench/_MOC|Benchmarks]] and [[src/scripts/_MOC|Scripts]], linked from the module map.

## Scope

- Maps of content and the vault index under `wiki/`.
- The changelog entry for 2026-12-15.
- Link repairs in the changelog and the maps.

## Known limits

- The parity check is run by hand. Nothing in CI fails when a source file lacks a mirrored page.
- Two source files are declared by more than one page: `packages/pudu/v0.1/src/Pudu/Eval.hs` and `.github/workflows/website-linux.yml`. Two website pages declare paths that do not resolve.
- The changelog keeps two literal bracket-and-parenthesis sequences that the audit reads as links. They are history text and were left unchanged.

## Exact next action

Re-run the parity audit in CI so a source file without a mirrored page fails the build.

## Referenced by

[[handoffs/_MOC]] · [[src/_MOC]] · [[CHANGELOG]]
