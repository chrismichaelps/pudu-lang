---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Target/Desktop.hs"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, backend, toolchain, desktop, target]
aliases: [Backend Desktop Target]
---

# Backend Desktop Target

## Purpose and interface

The closed set of desktop triples a native executable may be built for, and the
platform and architecture records each one carries. Pure: no process, path or
environment. The sibling of [[Backend Native Target]], which holds the mobile
names; the two share no type ([[Desktop Target Triples]]).

```text
data DesktopArch = DesktopArch
  { archName :: !String
  , archCondition :: !Text
  }

data DesktopPlatform = DesktopPlatform
  { platformSystem :: !String
  , platformCondition :: !Text
  , platformLinkFlags :: ![String]
  , platformLoaderFlags :: ![String]
  , platformSuffix :: !String
  , platformSplits :: !Bool
  }

data DesktopTarget = DesktopTarget
  { desktopTriple :: !Text
  , desktopArch :: !DesktopArch
  , desktopPlatform :: !DesktopPlatform
  }

desktopTargetNamed :: Text -> Maybe DesktopTarget
desktopTargetNames :: [Text]
desktopGuard :: DesktopTarget -> Text
compilerCandidates :: String -> String -> DesktopTarget -> [(String, [String])]
hostPlatform :: String -> DesktopPlatform
```

`desktopTargetNamed` accepts a canonical triple or one of the closed aliases.
`desktopTargetNames` lists the canonical triples. `desktopGuard` returns the
guard as one Text. `compilerCandidates` takes the host system name, the host
machine architecture, then the target; it returns program and argument pairs.
`hostPlatform` takes the host system name and returns its platform record, or
the common platform for a system outside the three named ones.

## Algorithm and invariants

- Two architecture records: `aarch64` (condition `defined(__aarch64__)`) and
  `x86_64` (condition `defined(__x86_64__)`).
- Four platform records, each built once as a const value:
  - linux glibc: system `linux`, loader flags `-ldl -rdynamic`;
  - linux musl: as glibc, with the condition requiring the absence of the glibc
    macro;
  - macOS: system `darwin`;
  - Windows: system `mingw32`, suffix `.exe`, no link flags, no splitting.
- The common base carries link flags `-lm -pthread`, no loader flags, an empty
  suffix and splitting enabled. The Windows record drops the math and thread
  libraries, as [[Backend Toolchain]] already states.
- Eight triples: `aarch64-linux-gnu`, `x86_64-linux-gnu`, `aarch64-linux-musl`,
  `x86_64-linux-musl`, `aarch64-apple-darwin`, `x86_64-apple-darwin`,
  `aarch64-w64-mingw32` and `x86_64-w64-mingw32`. Each is a const entry from its
  triple to its architecture and platform record.
- The alias table is closed and has ten entries, each resolving to the same
  record as its canonical triple:

  | Alias | Canonical triple |
  | --- | --- |
  | `aarch64-pc-windows-gnu` | `aarch64-w64-mingw32` |
  | `aarch64-unknown-linux-gnu` | `aarch64-linux-gnu` |
  | `aarch64-unknown-linux-musl` | `aarch64-linux-musl` |
  | `arm64-apple-darwin` | `aarch64-apple-darwin` |
  | `arm64-apple-macos` | `aarch64-apple-darwin` |
  | `x86_64-apple-macos` | `x86_64-apple-darwin` |
  | `x86_64-pc-linux-gnu` | `x86_64-linux-gnu` |
  | `x86_64-pc-windows-gnu` | `x86_64-w64-mingw32` |
  | `x86_64-unknown-linux-gnu` | `x86_64-linux-gnu` |
  | `x86_64-unknown-linux-musl` | `x86_64-linux-musl` |

- `desktopGuard` returns three lines: an `#if` that is true when the
  predefined macros match the target's platform condition and architecture
  condition, an `#error` naming the triple, and `#endif`. The guard follows the
  unit's own headers, which name the C library, and ends the unit. A unit the
  guard rejects does not reach the linker.
- `compilerCandidates system machine target` lists, in order:
  `<triple>-gcc`, `<triple>-clang`, `<triple>-cc`, each with no arguments; then
  one plain `cc` only when the host system equals the target's system:
  - on a `darwin` host, `cc` with `-target <arch>-apple-macos11.0`;
  - on any other host, `cc` with no arguments when the host machine equals the
    target architecture, and no `cc` otherwise.
- `hostPlatform` maps the host system name to one of the three named records,
  or to the common platform for any other name.

## Negative Logic (Prohibited Paths)

- No dispatch on a platform name anywhere outside the table. Callers receive
  the record and read its fields.
- No target outside the closed set, and no prefix matching on names.
- No candidate that reaches a compiler the host did not name. Candidates are
  names and arguments only; discovery and the process start belong to
  [[Backend Toolchain]].
- No cross-compiler or system header is installed or searched for here.

## Dependencies and consumers

`text` and `containers`. Consumed by [[Backend Toolchain]] (the desktop
toolchain request), [[Backend Toolchain Library]] (link flags and the TLS
library query), [[Pudu CLI]] (the `--target` value with `--native`), and
[[Backend Desktop Target Tests]].

## Resolved Grill Log

- **Q:** Why a record per platform rather than a sum type? **A:** The four
  platforms differ only in data; a sum type would make each consumer match on
  the platform, and a new platform would touch every match. _Rejected:_ one
  sum type shared with mobile targets, since a library and an executable need
  different fields ([[ADR-0035-desktop-target-triples]]).
- **Q:** Why a closed alias table instead of parsing the triple? **A:** A
  parser accepts forms the guard was never written for. The table names each
  accepted spelling, so the set of names is reviewable in one place.
- **Q:** Why does the guard check macros rather than run the compiler?
  **A:** The guard is part of the unit, so it is checked by the same compiler
  that builds the program, with no extra process. A compiler that cannot
  predefine the macro cannot build the target either.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Desktop Target Triples]] · [[Backend Native Target]] ·
[[Backend Toolchain]] · [[Pudu CLI]]
