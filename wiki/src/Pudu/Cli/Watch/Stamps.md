---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Watch/Stamps.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
tags: [module, cli, watch, run]
aliases: [Pudu CLI Watch Stamps, Watch Stamps]
---

# Pudu CLI Watch Stamps

## Purpose and interface

The files a watch looks at, and what it last saw of each. [[Pudu CLI Watch]] compares two readings
to find what changed between two looks, and uses the readings of the sources to decide whether a
change reaches the program. This module only reads the file system; it never decides what a change
means.

```text
type Stamps = [(FilePath, (UTCTime, Integer))]
watchedRoot :: FilePath -> IO FilePath
watchedStamps :: FilePath -> [FilePath] -> IO Stamps
changedNames :: Stamps -> Stamps -> [FilePath]
```

A stamp is the time a file was last written and its size. Readings are sorted by path, so two of
them compare directly.

## Algorithm and invariants

- The watched root is the nearest directory at or above the program's directory that holds a
  `pudu.toml`. A program outside any project watches its own directory.
- Under the root, a file is watched when it has the extension `.pudu` or is named `pudu.toml`.
  Each `--also` path is watched whole, every file in it whatever its kind. A path that is a file
  is watched alone.
- These names are never entered: `.git`, `.pudu`, `dist-newstyle`, `node_modules`, `target`,
  `.vercel`, `.DS_Store`, and any name ending in `~` or `.swp`. Directories that tools write are
  skipped so that a program's own output does not start it again.
- A directory that is one of the directories being walked is not entered again, so a link back to
  an ancestor ends that branch of the walk.
- A file that cannot be read or stamped is left out of the reading rather than failing the look.
- `changedNames` returns each path added, removed or whose stamp differs, in path order.

## Negative Logic (Prohibited Paths)

- No content hashing here. Stamps are cheap enough to read on every look. The digest of a source's
  text is taken by the compiler only when the watch checks the program.
- No watching of build output. A change written by the program's own build would start it again.
- No following of a directory the walk has already entered, so a cycle of links cannot hold the
  look forever.

## Dependencies and consumers

Depends only on the file system's listing, stamps and sizes. Consumed by [[Pudu CLI Watch]], which
owns the look, the settle and the restart decisions.

## Tests

`test/watch.mjs` and `test/watch-service.mjs` exercise the watched names through real edits of a
project directory: a source under the root, a file under an `--also` path, and an edit to a file
no program imports.

## Resolved Grill Log

Dated 2026-12-24.

- **Q:** Why is the root the project directory and not the program's directory? **A:** A service in
  a source directory still depends on modules in a sibling directory that the manifest names. A
  watch that looked only beside the program would miss those edits. _Rejected:_ the program's
  directory alone.
- **Q:** Why is a file under an `--also` path watched whatever its kind? **A:** Pages, data and
  styles are read by the program in ways only the program knows. Naming their kinds here would
  leave some of them unseen. _Rejected:_ a list of extensions.
- **Q:** Why are build directories skipped? **A:** A program that writes its own output into a
  watched directory would start itself again. The skipped names are the ones tools write.

## Referenced by

[[src/Pudu/_MOC]] · [[Pudu CLI Watch]]
