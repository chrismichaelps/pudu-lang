---
type: module
path: "@root/src/Pudu/Backend/Toolchain.hs"
fidelity: Active
domain: "[[Compilation Artifact]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, toolchain]
aliases: [Backend Toolchain, Native Toolchain Adapter]
---

# Backend Toolchain

## Purpose and interface

The one module in the compiler that starts another process: it finds a C11
compiler, invokes it on generated source with a fixed flag policy, captures
its output under a bound, waits a bounded time, and publishes the resulting
executable atomically. Everything external and therefore unreliable is
isolated here; [[Backend Emit]] and [[Compiler Lower]] never see a process,
a path, or an environment variable.

```haskell
data ToolchainRequest = ToolchainRequest
  { toolchainSource :: !Text
  , toolchainOutput :: !FilePath
  }

data ToolchainFailure
  = ToolchainNotFound !Text
  | ToolchainWrongTarget !Text !Text !Text
  | ToolchainInvocation !Text
  | ToolchainTimedOut !Int
  | ToolchainRejected !Text
  | ToolchainPublishFailed !Text

compileNative :: ToolchainRequest -> IO (Either ToolchainFailure Text)
```

A successful compile returns the compiler's captured output — normally empty
under the fixed policy, non-empty when the compiler had warnings to report.

`compileNative` consults the native cache ([[Backend Toolchain Cache]]) before
invoking the compiler and stores successful builds there. A cache hit returns
the stored warnings without starting a process.

## Algorithm and invariants

- Discovery: for the host build, `PUDU_CC` when set (used as given), otherwise
  `cc` found on `PATH`. For a desktop target, see Desktop targets below.
  Nothing is installed, guessed, or searched for in package managers.
- The translation unit is written to a temporary `.c` beside the output; the
  compiler is invoked structurally — never through a shell — with exactly
  `-std=c11 -O2 -Wall -Wextra -o <temporary> <source>`, preceded by the
  selection arguments of the chosen candidate (`-target` on macOS, none
  otherwise).
- Standard output and error are drained concurrently and retained up to a
  fixed bound (64 KiB combined); beyond it, capture continues but only the
  head is kept, marked as truncated. Process exit and both pipe drains share a
  bounded timeout (120 seconds by default, `PUDU_CC_TIMEOUT` seconds when set for
  testing, clamped so conversion to microseconds cannot overflow).
- On success the temporary executable is renamed onto the output path — the
  same-filesystem rename that makes publication atomic — and both temporary
  files are removed. On any failure the output path is untouched and both
  temporaries are removed.
- Failure translation: no accepted compiler → `ToolchainNotFound`; a `PUDU_CC`
  that refuses the target probe → `ToolchainWrongTarget`; start failure
  → `ToolchainInvocation`; expired process/capture deadline → the isolated compiler process group is
  killed on POSIX (the process is terminated on other platforms), cleanup is
  bounded, and
  `ToolchainTimedOut` carries the seconds; nonzero exit → `ToolchainRejected`
  with the captured output; rename failure → `ToolchainPublishFailed`.
- A successful compile with warnings still succeeds; the warnings are the
  success payload returned to the caller (tests assert the generated C is
  warning-free under the fixed policy).

- Process acquisition and cleanup are masked against asynchronous exceptions;
  cancellation still propagates after cleanup. Drain failures become typed
  invocation failures. Cleanup waits at most one second for process reaping
  and one second per drain cancellation, so ignored TERM or inherited pipes
  cannot keep the caller waiting indefinitely. POSIX group identity is saved
  before waiting, because the compiler may exit while descendants retain pipes.

## Negative Logic (Prohibited Paths)

- No shell interpolation, no globbing, no `sh -c`; arguments are passed as a
  list.
- No unbounded retention: a compiler that prints forever cannot exhaust the
  compiler's memory, and a compiler that never exits cannot hang the build.
- No partial publication: the output path never holds a truncated or
  half-written executable.
- No fallback compiler after a semantic compile failure; a rejection is
  reported, not retried elsewhere.
- No guessed flags: the policy is the four flags above, and nothing reads
  them from the environment.

## Dependencies and consumers

Requires `process`, `directory`, and `filepath` (all already library
dependencies) and [[Diagnostic Native]] through the caller for the message
vocabulary. Consumed by the `pudu build --native` path in [[Pudu CLI]];
described by [[Native Toolchain]]. This is the seam's only production
adapter, per [[ADR-0002-compiler-pipeline]].

## Grill Log

- **Q:** Why `PUDU_CC` at all? **A:** A developer with two compilers needs a
  way to say which one without the tool guessing, and the test suite needs to
  point the seam at scripted compilers to exercise `E6003`–`E6006`. It is an
  explicit, documented input — the alternative is magic discovery order.
  _Rejected:_ probing for `clang`/`gcc` by version and preference.
- **Q:** Why a fixed `-O2 -Wall -Wextra` policy rather than configurable
  flags? **A:** The artifact must be reproducible from the same program; flags
  that vary by environment make two builds of one program differ. A user who
  wants other flags has the generated C — emission is deterministic and
  documented — but the compiler's own build contract does not vary.
  _Rejected:_ a flags passthrough.
- **Q:** Why drain both pipes concurrently? **A:** A compiler that writes a
  lot of diagnostics while the parent reads only one stream will block on the
  other and appear to hang until the timeout; concurrent bounded drains turn
  that into an `E6005` with the real output. _Rejected:_ sequential reads
  after `waitForProcess`.
- **Q:** Why is the timeout override an environment variable and not a CLI
  flag? **A:** It exists for tests, not users; a flag would make the timeout
  part of the build contract, while the environment override is invisible
  unless deliberately set. _Rejected:_ a `--timeout` build option.

- **Q:** Does waiting only for the compiler enforce the deadline? **A:** No.
  Compiler exit plus both pipe drains must finish inside the same deadline;
  children can retain inherited descriptors after the compiler exits. Cleanup
  force-kills the saved POSIX process group and bounds reaping and drain
  cancellation. _Rejected:_ TERM followed by an unbounded process/drain wait.
- **Q:** May cancellation leak a compiler or publish a partial executable?
  **A:** No. Mask resource acquisition, restore interruptibility for waiting,
  and run bounded cleanup on exceptions before propagating cancellation.
  Publication remains after successful process and capture completion only.

## Dynamic loader (#850)

A program whose C carries `foreignLoaderMarker` links `-ldl` on Linux; other platforms keep the loader in the C library.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[src/Pudu/_MOC]] · [[Native Toolchain]] ·
[[Backend Emit]] · [[Compilation Artifact]] · [[Pudu CLI]] · [[Backend]] ·
[[ADR-0002-compiler-pipeline]]

## Host link libraries (#846)

After the source, non-Windows compilers receive `-lm` and `-pthread`; the
MinGW target receives neither. Resolved Grill Log: left-to-right linkers need
the libraries after the object that uses them, and the host runtime's math and
thread calls are the only new dependencies.
- Link every system library always? No: a library is named after the others
  only when the generated C includes its header, so a program that never
  compresses needs no zlib on the machine that builds it. The marker line is
  owned by [[Native Host Compression]].
- Where is the TLS library? Its marker line is owned by [[Native Host TLS]].
  Its headers sit outside the default search path on some systems, so the
  flags are the ones the machine's own package description (`pkg-config`)
  gives; a machine without that description gets the plain library names.
  Rejected: fixed include paths, which name one machine's layout.

## Native host sources (#856)

Resolved Grill Log: select [[Native Toolchain Host Sources]] before invoking the compiler. Only marked programs create the private source directory, and the directory follows the invocation lifetime.

## Shared runner (#878)

[[Backend Toolchain Process]] owns process execution, capture, and the failure
type. This module keeps compiler discovery, flags, link libraries and atomic
executable publication, and re-exports the failure type.

Resolved Grill Log: the caller supplies structural arguments; extracting the
runner preserves the host executable's process and publication contracts.

## Parallel C units (#1003)

- `unitPlan` decides the unit count. `PUDU_C_UNITS` sets it for any source.
  Otherwise a source of at least 4,000,000 characters splits one unit per
  processor (at most 8) when the compiler reports itself as clang, whose link
  optimizes across units with `-flto=thin`.
- Windows, smaller sources, a gcc-like compiler, programs with host sources,
  and programs that use the foreign loader keep one unit. The foreign loader
  looks the program's own symbols up as it runs, and a whole-program link would
  drop such functions.
- The compiler is probed with `--version` only when a split is planned, bounded
  to 5 seconds.
- Units compile concurrently with `forkFinally`, so a compile that throws still
  answers. A library's `-I`, `-D` and `-isystem` flags reach every unit, and its
  link flags reach only the link. The units' directory is removed afterwards.
- Resolved Grill Log: **Q:** Why link with ThinLTO instead of keeping one unit?
  **A:** The website's 25 MB unit took 70 s at `-O2` on one core; eight units with
  `-flto=thin` take 28 s and serve the same pages at the same or better speed
  (module page 424 to 445–470 requests a second, home page about 1,430 to
  1,370–1,455), while eight plain units lose about 4%. The whole website build
  went from about 92–104 s to 50 s.

The unit pass itself is [[Toolchain Split]].

## Desktop targets (#1190)

`ToolchainRequest` gains `toolchainTarget :: Maybe DesktopTarget` ([[Backend Desktop Target]]).
`Nothing` is the host build, unchanged. A `Just` target names a triple and its platform
record; the compiler is still started only here.

- A desktop build runs each candidate on the target's probe (`targetProbe` in
  [[Backend Desktop Target]]) with `-fsyntax-only`, reading the unit on standard input as
  `-x c`. The probe is not run through the bounded runner; it is wrapped in a `timeout` of
  `timeoutSeconds`, the same limit the compile itself uses. A candidate whose probe exits
  nonzero is refused, and the probe's output is kept. A candidate that cannot start, or does
  not answer within the limit, is not refused; the compile then reports the failure.
- `PUDU_CC` set: that program is probed. A refusal fails the build with
  `ToolchainWrongTarget` (`E6002`), naming the compiler, the triple and the probe output. The
  output path is not written.
- `PUDU_CC` unset: the candidates of `compilerCandidates` are tried in order. Each one found
  on `PATH` is probed; a refusing candidate is passed over and the next is tried. When no
  candidate is accepted the build refuses with `ToolchainNotFound` (`E6002`), naming every
  candidate looked for. Nothing is installed and no package manager is consulted.
- Link flags, host sources and unit splitting follow the target platform record, never the
  machine running the compiler. A Windows target keeps the MinGW link without the math and
  thread libraries.
- The TLS library is asked of the chosen candidate's describer: `<triple>-pkg-config` for a
  target of another architecture, and the host's own `pkg-config` when the machine's
  architecture is the target's ([[Native Host TLS]]).
- The compiler program, its arguments, the link flags, the libraries and the source are the
  cache key ([[Backend Toolchain Cache]]), so builds that differ in any of them never share an
  executable.

### Resolved Grill Log

- **Q:** Why probe a `PUDU_CC` the user set? **A:** The user named it, but the tool cannot
  know which triple it builds for. A host compiler would silently produce a host binary, so
  the probe turns a wrong compiler into a refusal. _Rejected:_ trusting `PUDU_CC` without a
  check ([[ADR-0035-desktop-target-triples]]).
- **Q:** Why does discovery pass over a refusing candidate instead of falling back to `cc`?
  **A:** A plain `cc` is a candidate only when it shares the target's system and
  architecture. Otherwise it would build for the host, so falling back to it is the silent
  wrong-binary case. A `PATH` candidate that refuses is simply skipped.
