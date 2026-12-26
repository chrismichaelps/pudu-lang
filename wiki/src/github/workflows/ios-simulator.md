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
smoke with `--require-simulator`. Before the smoke, run [[UIKit Coverage Tests]] and the [[UIKit Coverage Inventory]] check against the runner's SDK. The workflow runs on pull requests and on pushes to `dev`.

The `native-ffi` job runs across a 3-shard parallel matrix (`shard: [1, 2, 3]`, `fail-fast: false`), each with a 45-minute timeout. Shard 1 runs the foreign smoke (C/ObjC/Swift), occupied-output check, core UI apps, and the first refusal group; shard 2 runs navigation, refresh, fetch, gallery, services, glass, showcase, and the remaining refusals; shard 3 runs the iPad / non-iPhone device matrix and the pre-iOS-26 material fallback without booting an unused iPhone simulator. The compiler is built with `-O1` (cached in `ios-dist-O1-<os>-<ref>-<sha>`) so each `pudu build` executes 3–4x faster than `-O0`, and `~/.cache/pudu` is cached to reuse compiled `pudu_ios_host.o` objects. The job sets `PUDU_CC_TIMEOUT=600`.
The native-ffi job has a 75-minute timeout. The simulator step boots an iPhone and an iPad and runs the full device matrix, including the capability run. The job sets `PUDU_CC_TIMEOUT=600`: the C compiler's default wait of 120 seconds was exceeded on a contended hosted runner while compiling the app for the simulator, and the limit bounds a hung compiler rather than a correct translation.
The native-ffi job has a 60-minute timeout and runs as a three-shard matrix (`PUDU_IOS_SHARD` 1/3, 2/3, 3/3). Each shard runs the parts of [[iOS Simulator Run]] whose name hashes to it; one shard boots the iPad matrix. Apps are prebuilt in parallel by [[iOS App Builds]] and cached per shard and commit: an `actions/cache` step restores `~/Library/Caches/pudu-ios-suite` under `ios-apps-<shard>-<sha>`, falling back to the latest cache for that shard.

The workflow path filters include `test/ios-app-builds.mjs`, `test/ios-foreign-apps.mjs` and `examples/mobile/**`, so changes to the suite, its foreign apps or the examples trigger the run.

Build steps restore two caches before `cabal update`. The first holds the cabal store (`~/.local/state/cabal/store` and `~/.cabal/store`), keyed on the hashes of `*.cabal` and `cabal.project*`. The second holds `dist-newstyle`, keyed `ios-dist-<os>-<ref>-<sha>`, restoring from the same ref and then from `refs/heads/dev`. Recompilation is decided by source hashes, so only changed modules compile again.

- The `cabal update` step retries after 20 seconds and then 60 seconds when the package index mirror refuses a request with 403. A third refusal fails the job. Signature checks on the index are unchanged.

The run step sets `PUDU_IOS_BUILD_JOBS=2` and `PUDU_CC_TIMEOUT=600`. A hosted runner has few cores, two builds at a time keep the simulator responsive, and the C compiler gets time to finish.

## Resolved Grill Log

- Keep the workflow path-filtered and cancel superseded runs of the same ref.
- Use a runner image whose default Xcode meets the floor in [[Native Platform Adoption]], and its installed simulator runtimes. An older Xcode or a missing runtime fails the job so every successful run proves the C foreign call executed.
- A feature branch is checked by its pull request, so its push does not start the gate again. (refs #1347)
- **Q:** Why 75 minutes? **A:** The device matrix (iPhone and iPad, with the capability run) exceeded 40 minutes on a contended hosted runner while every check passed; caching the cabal store and build tree removes most of the twelve-minute compile. _Rejected:_ dropping the iPad from CI.
- **Q:** Why does a feature-branch push not run this workflow? **A:** A branch is checked by its pull request; running again on its push checked the same commit twice and held macOS machines (refs #1347).
- **Q:** Why retry instead of continuing without the index? **A:** A stale or missing index could resolve different dependencies, so the job still fails after the third refusal.

## Referenced by

[[src/_MOC]] · [[iOS Simulator Run]] · [[Native Mobile Targets Delivery]] · [[UIKit Coverage Inventory]]
