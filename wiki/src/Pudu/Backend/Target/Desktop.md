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

data CompilerCandidate = CompilerCandidate
  { candidateName :: !String
  , candidateSelection :: ![String]
  , candidateDescriber :: !String
  }

desktopTargetNamed :: Text -> Maybe DesktopTarget
desktopTargetNames :: [Text]
targetProbe :: DesktopTarget -> Text
compilerCandidates :: String -> String -> DesktopTarget -> [CompilerCandidate]
hostCompiler :: CompilerCandidate
targetDescriber :: DesktopTarget -> String
hostPlatform :: String -> DesktopPlatform
```

`desktopTargetNamed` accepts a canonical triple or one of the closed aliases.
`desktopTargetNames` lists the canonical triples. `targetProbe` returns the
probe unit for a target. `compilerCandidates` takes the host system name, the
host machine architecture, then the target; it returns the candidates in the
order to look for them. A candidate names the program, the arguments that
select the target, and the tool that describes the libraries it links.
`hostCompiler` is the machine's own `cc` with no selection, described by the
host's `pkg-config`. `targetDescriber` is `<triple>-pkg-config`.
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

- `targetProbe` is a unit of three parts: `#include <stdlib.h>`, which makes the
  compiler name the C library through the target's headers; an `#if` that is
  true when the predefined macros match the target's platform condition and
  architecture condition; an `#error` naming the triple, and `#endif`. The
  probe is not appended to the program. [[Backend Toolchain]] runs each
  candidate on it with `-fsyntax-only` before the build, and a candidate that
  refuses is passed over.
- `compilerCandidates system machine target` lists, in order:
  `<triple>-gcc`, `<triple>-clang`, `<triple>-cc`, each with no selection
  arguments and the describer `<triple>-pkg-config`; then one candidate for the
  machine's own `cc`, only when the host system equals the target's system:
  - when the machine's architecture equals the target's, `hostCompiler` with the
    selection below, described by the host's `pkg-config`;
  - otherwise, on a `darwin` host, `cc` with the selection below, described by
    `<triple>-pkg-config`;
  - otherwise no `cc` candidate.
  The selection is `-target <arch>-apple-macos11.0` on a `darwin` host and
  empty elsewhere.
- `hostPlatform` maps the host system name to one of the three named records,
  or to the common platform for any other name.

## Negative Logic (Prohibited Paths)

- No dispatch on a platform name anywhere outside the table. Callers receive
  the record and read its fields.
- No target outside the closed set, and no prefix matching on names.
- No candidate that reaches a compiler the host did not name. Candidates are
  names, arguments and describer names only; the probe, the discovery and the
  process start belong to [[Backend Toolchain]].
- No cross-compiler or system header is installed or searched for here.

## Dependencies and consumers

`text` and `containers`. Consumed by [[Backend Toolchain]] (the desktop
toolchain request), [[Backend Toolchain Library]] (link flags and the TLS
library query), [[Pudu CLI]] (the `--target` value with `--native`), and
[[Backend Desktop Target Tests]].

## Grill Log

- **Q:** Do desktop and mobile target names share a type? **A:** No. The two catalogues share no type, so each keeps its own names.

- **Q:** Why a record per platform rather than a sum type? **A:** The four
  platforms differ only in data; a sum type would make each consumer match on
  the platform, and a new platform would touch every match. _Rejected:_ one
  sum type shared with mobile targets, since a library and an executable need
  different fields ([[ADR-0035-desktop-target-triples]]).
- **Q:** Why a closed alias table instead of parsing the triple? **A:** A
  parser accepts forms the probe was never written for. The table names each
  accepted spelling, so the set of names is reviewable in one place.
- **Q:** Why probe each candidate instead of checking the macros inside the
  program's unit? **A:** A refusal inside the unit stops the build after the
  candidate is already chosen, so a `PATH` compiler for another target would
  end the build. The probe runs before the build, so a refusing candidate is
  passed over and the next one is tried. The cost is one short process per
  candidate on a desktop build.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Desktop Target Triples]] · [[Backend Native Target]] ·
[[Backend Toolchain]] · [[Pudu CLI]]
