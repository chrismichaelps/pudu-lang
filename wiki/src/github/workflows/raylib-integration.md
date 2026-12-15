---
type: module
path: "@root/.github/workflows/raylib-integration.yml"
fidelity: Active
aliases: [Raylib Integration CI]
tags: [module, test, delivery, ffi]
---

# Raylib Integration CI

Run `test-fixtures/integration/UsesRaylib.pudu` against a pinned Raylib shared library on `ubuntu-latest`. The workflow starts on manual dispatch, on pull requests to `dev` that touch the FFI runtime, the foreign declaration parser, checker and evaluator, the Pudu foreign modules, the package manifest or the fixture, and on a weekly schedule (Monday 06:41 UTC). Its concurrency group `raylib-ffi-integration` queues runs without cancelling them. Its token has read-only `contents` permission.

The `shared-library` job has a 15-minute timeout. It installs the pinned GHC and Cabal through `haskell-actions/setup`, then installs the Raylib build dependencies (CMake, ALSA, Mesa GL and GLU, and the X11 development packages). It fetches the commit in `RAYLIB_COMMIT` at depth 1 into `$RUNNER_TEMP/raylib`, configures a shared, release build without examples, and builds it with two parallel jobs.

The package index step runs `cabal update` and retries after 20 seconds and then 60 seconds when the mirror refuses a request with 403. A third refusal fails the job. Signature checks on the index are unchanged. The final step runs the fixture with `cabal run -v0 pudu -- run` and `LD_LIBRARY_PATH` set to the Raylib build directory, so the program loads the library built in the earlier step.

## Resolved Grill Log

- **Q:** Why retry instead of continuing without the index? **A:** A stale or missing index could resolve different dependencies, so the job still fails after the third refusal.
- **Q:** Why pin a commit rather than a release? **A:** The fixture calls a fixed build of the library, so the result does not change when upstream moves. Updating `RAYLIB_COMMIT` is the only change needed to test a new version.
- **Q:** Why a separate workflow? **A:** The job builds a third-party C library and needs desktop graphics packages, which the compiler jobs do not install.

## Referenced by

[[src/_MOC]] · [[github/workflows/ci]]
