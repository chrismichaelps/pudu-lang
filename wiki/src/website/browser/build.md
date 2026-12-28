---
type: script
path: "@root/website/browser/build.sh"
fidelity: Active
tags: [website, browser, build, wasm]
aliases: [website browser build]
---
# Website Browser Build

The build script for the search program. It compiles [[website Browser]] natively to C11 with the Pudu
compiler, compiles that C with [[website browser runtime]] to WebAssembly, and writes the module into the
asset folder of [[website AssetBuild]].

The script fails if any stage fails and writes nothing on failure, so the asset folder never holds a
module built from a stale C file. The output name carries the module's content digest, which the asset
version of [[website Service Assets]] includes.

## Interface

| Item | Purpose |
| --- | --- |
| input | `website/browser/Browser.pudu`, `website/browser/runtime.c` |
| output | one `.wasm` module, named by its digest, in the asset output folder |

## Invariants

- Compilation is native and then WebAssembly; no stage is skipped.
- The module exports only the entry point the host calls and the runtime's output hand-off.
- The compiler and the C toolchain are pinned by the build's own version check.

## Grill Log

- **Q:** Build the module inside the page build? **A:** No. _Rationale:_ the module changes rarely and
  has its own toolchain; a separate script can be run on its own. _Rejected:_ a compile step in every
  page build.
- **Q:** Publish a module without its digest? **A:** No. _Rationale:_ a digest name lets the immutable
  cache serve it safely. _Rejected:_ a fixed file name.

Resolved Grill Log: the browser build compiles the program through C11 to WebAssembly and writes a
digest-named module only when every stage succeeds.

## Referenced by

[[website Browser]] · [[website browser runtime]] · [[website AssetBuild]]
