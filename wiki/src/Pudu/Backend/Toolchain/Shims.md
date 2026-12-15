---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Toolchain/Shims.hs"
fidelity: Active
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, toolchain, mobile]
aliases: [Backend Toolchain Shims]
---

# Backend Toolchain Shims

## Purpose and interface

Compiles the portable C shims that packaged foreign libraries need into objects
beside a mobile unit ([[Native Mobile Targets]]). The objects join the unit's
static library or application ([[Backend Toolchain Library]],
[[Backend Toolchain Android]]).

```haskell
compileShims :: FilePath -> [String] -> FilePath -> Text -> Int
  -> IO (Either ToolchainFailure ([FilePath], Text))
```

The arguments are the target's compiler, its flags, the staging directory, the
unit source and the deadline in seconds. The result is the object paths and the
text the compiles printed.

## Table of shims

The module holds a table of prebuilt records, one per portable shim. Each record
has a marker, a translation unit and the packaged files that unit reads
([[Native Toolchain Host Sources]]).

| Shim | Marker selects it | Translation unit |
|------|-------------------|------------------|
| database | the SQLite source marker | `pudu_sqlite.c` |
| systems | the system source marker | `pudu_sys.c` |

## Algorithm and invariants

- A shim is selected when its marker occurs in the unit source. A unit with no
  marker selects no shim and compiles nothing.
- Each selected shim compiles to one object with the target's compiler and
  flags, `-I` the staging directory, `-c` the translation unit and `-o` the
  object.
- The cache key is the compiler, the translation unit name with the flags, and
  the content of the shim's packaged files. A hit restores the object and its
  warnings from [[Backend Toolchain Cache]]. Staging happens only on a miss.
- A miss writes the packaged files at their relative paths
  ([[Native Toolchain Host Sources]]), then compiles through
  [[Backend Toolchain Process]]. A stored object is published under its key.
- Objects are returned in table order, and their warnings concatenate in the
  same order. The first failed compile stops the run and its failure is
  returned.
- The table is the same for every mobile target. The target decides only the
  compiler and the flags.

## Negative Logic (Prohibited Paths)

- No per-platform branch in this module.
- No shim is compiled for a unit that does not select it.
- No staging on a cache hit.
- Desktop builds do not use this module; they pass the sources to their single
  compile.

## Dependencies and consumers

[[Backend Toolchain Cache]], [[Backend Toolchain Process]],
[[Native Toolchain Host Sources]]; `filepath`, `text`. Consumed by
[[Backend Toolchain Library]] and [[Backend Toolchain Android]].

## Grill Log

- **Q:** What does compiling the shims produce? **A:** One object per shim, each returned with its path and text, so the caller can link them into the unit.

- **Q:** Why objects in the archive rather than sources passed to one compile, as
  desktop builds do? **A:** A mobile unit is archived, not linked, and an object
  is reused between builds.
- **Q:** Why one table rather than a function per shim? **A:** A new shim is one
  entry that every mobile build picks up; separate functions let one build carry
  a shim another lacked (#1192).
- **Q:** Why does the systems shim avoid calls newer than Android API level 24
  rather than raising the minimum level? **A:** The Android targets build for
  level 24, and a higher minimum would drop devices below it. The UTC timespec
  reads `clock_gettime(CLOCK_REALTIME)` (`timespec_get` needs level 29) and
  `getrandom` goes through `syscall(__NR_getrandom)` (the C library wraps it from
  level 28), so one source compiles on every Android target.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Backend Toolchain Library]] · [[Backend Toolchain Android]]
