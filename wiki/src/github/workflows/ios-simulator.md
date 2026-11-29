---
type: module
path: "@root/.github/workflows/ios-simulator.yml"
fidelity: Active
aliases: [iOS Simulator CI]
tags: [module, test, delivery, mobile]
---

# iOS Simulator CI

Run [[iOS Simulator Run]] on the Apple silicon `macos-26` GitHub-hosted runner
for changes to the compiler, its Cabal configuration, or the smoke itself.
Build the compiler with the repository's pinned GHC and Cabal and run the
smoke with `--require-simulator`. Before the smoke, run [[UIKit Coverage Tests]] and the [[UIKit Coverage Inventory]] check against the runner's SDK.

The `native-ffi` job runs across a 3-shard parallel matrix (`shard: [1, 2, 3]`, `fail-fast: false`), each with a 45-minute timeout. Shard 1 runs the foreign smoke (C/ObjC/Swift), occupied-output check, core UI apps, and the first refusal group; shard 2 runs navigation, refresh, fetch, gallery, services, glass, showcase, and the remaining refusals; shard 3 runs the iPad / non-iPhone device matrix and the pre-iOS-26 material fallback without booting an unused iPhone simulator. The compiler is built with `-O1` (cached in `ios-dist-O1-<os>-<ref>-<sha>`) so each `pudu build` executes 3–4x faster than `-O0`, and `~/.cache/pudu` is cached to reuse compiled `pudu_ios_host.o` objects. The job sets `PUDU_CC_TIMEOUT=600`.

Build steps restore two caches before `cabal update`. The first holds the cabal store (`~/.local/state/cabal/store` and `~/.cabal/store`), keyed on the hashes of `*.cabal` and `cabal.project*`. The second holds `dist-newstyle`, keyed `ios-dist-<os>-<ref>-<sha>`, restoring from the same ref and then from `refs/heads/dev`. Recompilation is decided by source hashes, so only changed modules compile again.

## Resolved Grill Log

- Keep the workflow path-filtered and cancel superseded runs of the same ref.
- Use a runner image whose default Xcode meets the floor in [[Native Platform Adoption]], and its installed simulator runtimes. An older Xcode or a missing runtime fails the job so every successful run proves the C foreign call executed.
- Feature pushes run the gate before stacked pull requests target dev.
- **Q:** Why 75 minutes? **A:** The device matrix (iPhone and iPad, with the capability run) exceeded 40 minutes on a contended hosted runner while every check passed; caching the cabal store and build tree removes most of the twelve-minute compile. _Rejected:_ dropping the iPad from CI.
- **Q:** Why give the C compiler ten minutes here? **A:** The job's own app build exceeded the two-minute default on a shared runner and reported E6004 although the same build takes seconds on a machine to itself. _Rationale:_ the wait bounds a compiler that has hung; the same bound is set for the suite job. _Rejected:_ lowering the emission's output size to fit the default, which would trade a runner's load for the compiler's work.

## Referenced by

[[src/_MOC]] · [[iOS Simulator Run]] · [[Native Mobile Targets Delivery]] · [[UIKit Coverage Inventory]]
