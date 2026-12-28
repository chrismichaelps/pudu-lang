---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Manifest.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Compiler]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.56
depth_status: DEEP
coupling: 2.0
interface_stability: 0.78
tags: [module, deep]
aliases: [Compiler Manifest]
---

# Compiler Manifest

## Purpose

Read the one project manifest governing a source root and turn it into an immutable resolution
snapshot whose dependencies and language diagnostics agree about the exact bytes read.

## Interface

### Signatures

```haskell
data Manifest
data AppConfig
data Dependency
data ManifestSnapshot
data ManifestMetrics

defaultAppConfig :: AppConfig
readManifestSnapshot :: FilePath -> IO ManifestSnapshot
manifestSnapshotSearchRoots :: ManifestSnapshot -> [FilePath]
manifestSnapshotDiagnostics :: ManifestSnapshot -> [Diagnostic]
manifestSnapshotMetrics :: ManifestSnapshot -> ManifestMetrics

parseManifest :: Text -> Manifest            -- from Compiler.Manifest.Parse
readManifest :: FilePath -> IO Manifest
findManifestRoot :: FilePath -> IO (Maybe FilePath)
sourceDirectoryIn :: FilePath -> Manifest -> IO FilePath
manifestVersionDiagnostics :: FilePath -> IO [Diagnostic]
manifestPermissions :: Manifest -> [(Text, Text, Int)]
```

### Governance

- A snapshot walks upward at most six directories, reads the `pudu.toml` it finds once, and the one of each package
  reached by path once, resolves the project's source and dependency paths against that manifest's directory,
  deduplicates them in search order, and probes each unique root once.
- `sourceDirectoryIn` is the one rule for where a package keeps its modules: the `source` its manifest gives, or `src`, or its own directory when that is not there. The project, a package named by path, an installed package and a release all use it.
- A path dependency that has a `pudu.toml` is a package: it gives its source directory, and the packages it names by path are searched after every one named before them. A directory without a manifest is searched itself.
- In a workspace ([[Package Workspace]]) a dependency that names one of its packages is followed to its directory, and any other name to what the lock at the top says it needs. Only the locked packages reached this way are searched, so a package cannot import what only a neighbour declares. Elsewhere every locked package is searched.
- `package.language` validation uses the parsed manifest and retained contents from the same snapshot.
  It never rediscovers or rereads the manifest merely to produce `E2090`.
- A missing manifest is valid and produces an empty snapshot. An unreadable discovered manifest
  retains its path and produces the existing structured diagnostic.
- Snapshot metrics count ancestor manifest checks, manifest reads, and dependency-root existence
  probes. Counts belong to the value and require no mutable global instrumentation.
- Compatibility entry points remain available; each creates or reads its own fresh state. The program
  compiler consumes one snapshot through [[Compiler Library]].

### Linkage

- **Requires:** [[Diagnostic Model]], [[Source]], [[Pudu Version]].
- **Consumed by:** [[Compiler Library]], lint configuration, and manifest-focused program tests.

## Algorithm

Normalize the source root, walk toward the filesystem root for at most six candidates, and stop at
the first `pudu.toml`. Read that file once, retaining both its path and contents, parse recognized
package and dependency keys, resolve dependency paths, remove duplicates without reordering, and
probe unique paths. Derive compatibility results and language diagnostics from the retained value.

## Negative Logic (Prohibited Paths)

- No network, registry fetch, or process-global cache, and no manifest read twice in a snapshot. A
  checked lock contributes installed search roots without fetching packages.
- No second read for version diagnostics and no repeated dependency probe within a snapshot.
- No sorting of dependency roots: declaration order is semantic resolution precedence.

## Edge Cases

- No manifest means zero reads, zero dependency probes, and no diagnostics.
- A manifest may be created, removed, or changed between compiler invocations; a later snapshot sees
  the new state.
- Repeated dependency paths keep their first position and incur one existence probe.
- An invalid or incompatible language constraint reports against the retained manifest contents.

## Depth

DEPTH 0.56 (DEEP). The module owns bounded project discovery, byte-consistent parsing and
diagnostics, ordered dependency-root resolution, and deterministic measurement of setup work.

## Grill Log

- **Q:** Where do install settings live? **A:** `[install]`, read as `manifestInstall` key/value pairs (`registry`, `min-release-age`). _Rationale:_ they belong to the project. _Rejected:_ environment only.

- **Q:** Should version validation call `readManifest` after dependency discovery? **A:** No.
  _Rationale:_ two reads can observe different files and double startup IO. One snapshot makes the
  diagnostic and search graph coherent. _Rejected:_ independent convenience calls in the graph walk.
- **Q:** Should dependency manifests be followed recursively? **A:** Yes, along path dependencies. _Rationale:_ `pudu install` reads them and accepts the project, so a compile that did not left every module of the second package missing after an install that succeeded, and a package made by `pudu init --lib` could not be used by path at all. _Rejected:_ asking the project to name `<package>/src` and every package its packages name, which copies their manifests into its own.
- **Q:** What if packages named by path name one another? **A:** Each directory is searched once, so reading ends. `pudu install` is what refuses the cycle.
- **Q:** Should roots be deduplicated by their written spelling? **A:** No, by canonical path.
  _Rationale:_ a compile root and a manifest path can spell one directory differently, which
  searched `src` twice for a file already under it. _Rejected:_ string equality; dropping only the
  manifest `source` while keeping a `src = "src"` self dependency.
- **Q:** Should snapshots persist between commands? **A:** No. _Rationale:_ independent invocations
  must observe environment and filesystem changes without timestamps or invalidation. _Rejected:_
  global cache; mtime cache; watch-service dependency.

## Referenced by

[[src/Pudu/Compiler/_MOC]] · [[Compiler Library]] · [[Compiler Program]]

## Dependency sources and installed packages

The manifest's own `source` directory is an implicit project search root. A suite in `test/` can
import the modules it tests without declaring a path dependency on its own `src/`; the compiler
searches that source root before external dependency roots. When the file already lives under that
source root, the root is not added twice. Existing manifests that explicitly name
`src = "src"` remain readable and their duplicate root is searched once. Roots are compared by
canonical path, so `src`, `src/`, `./src/`, and an absolute spelling are one directory; the
returned root keeps the first spelling in search order. This keeps a generated
package free of local-only self dependencies, which repository consumers cannot resolve.

A dependency is a `DependencySource`: a path (bare string or `{ path = … }`), a repository
(`{ git = …, rev|tag|branch = … }`), a registry requirement under a `@handle/name` key, or an
unreadable value kept with its reason and line so `pudu install` can point at it. The package section
also yields `version`, `root`, `description`, `license`, and `keywords`.

The snapshot reads `pudu.lock` beside the manifest and adds each locked package's source directory in
`deps/` as a package root, kept apart from the project's own roots. It fetches nothing and digests
nothing; a lock it cannot read is `E7201`, and a locked package missing from `deps/` is `E7202` telling
the reader to run `pudu install`. See [[architecture/PACKAGES]].

## Application identity (#978)

`manifestApp` reads the `[app]` table in written order: each key, its value as written and its line. [[Pudu Backend Identity]] settles those entries over the defaults the build derives from the program's file name. With no manifest, or no `[app]` table, the defaults apply. `emptyManifest` is exported as that empty value for the build.

## Permissions (#976)

`manifestPermissions` reads the `[app.permissions]` table in written order: each entry's key, its reason and its line. The entries are settled against the kinds the program requests by [[Pudu Backend Permissions]], which refuses the build for an undeclared request, an unknown key or an empty reason.

## Application scheme (#978)

The `appConfigScheme` field of `AppConfig` is removed. No build step read it. The URL schemes of an application come only from `scheme` and `schemes`, which [[Pudu Backend Identity]] reads.

Resolved Grill Log: a field no reader consumes would stay as a second place to set the scheme. Removing it leaves one source for the scheme, the `[app]` table entries that the identity check settles.

Reads the manifest and lock through [[Package Project File]].
