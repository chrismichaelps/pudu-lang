---
type: module
path: "@root/test/gates.sh"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, release, gates]
aliases: [Repository Gates]
---

# Repository Gates

## Purpose and interface

[[Ark Assets Gate]] validates texture sampling, failure diagnostics and nested distribution data.

[[Ark Build Gate]] verifies packs, pack mounts, cook/load, a positioned refusal and shipping.

[[Ark Net Gate]] verifies acknowledgement windows, the header format, replication deltas, a
positioned refusal and shipping.

[[Ark UI Gate]] verifies widget interaction, focus traversal, rendering, a positioned refusal
and shipping.

[[Ark Game Gate]] verifies the fixed-step scene loop, camera rigs, a positioned refusal and
shipping.

[[Ark Audio Gate]] verifies bus mixing, spatialization, PCM output, a positioned refusal and
shipping.

[[Ark Animation Gate]] verifies clip sampling, blending, state machines, a positioned refusal and
shipping.

[[Ark Physics Gate]] verifies scenarios, numeric boundaries, diagnostics and shipping against
the optimized compiler alongside the other focused engine checks.

[[Ark Matrix Gate]] follows the root math gate with algebra/projection and nested data-file
coverage. Resolved Grill Log: fixed math regressions remain executable in ordinary gate runs.
[[Ark Layer Tests]] and [[Ark Layer Gate]] run before compilation to enforce engine import
architecture. Resolved Grill Log: architectural defects fail independently of runtime acceptance.

[[Ark Math Gate]] checks shipped Ark resolution, numerical regressions and wrong-width refusal
against the same freshly built optimized compiler. Resolved Grill Log: interpreted evidence
does not imply native engine performance.

[[Ark Layer Tests]] and [[Ark Layer Gate]] run before compilation to enforce engine import
architecture. Resolved Grill Log: architectural defects fail independently of runtime acceptance.

Run the production release checks in a fixed order and report every failing gate: warning-free
optimized build, optimized full suite, Pudu formatting, diagnostic identities, API coverage, live
language-server sessions, documentation parity, the generated-project workflow, a real lint
command whose clean and failing exit statuses plus JSON output are checked outside the test runner,
and the peak memory of the file-streaming readers at ten times the input.

[[Concurrent Release Gate]] checks that the bounded concurrency helpers keep live memory flat
across repeated calls.
[[Desktop Configure Gate]] checks each refused window setting by name and the builtin's types.
[[Lane Collection Gate]] checks that lane kernel buffers share collections rather than forcing
one per call.
Native executables agree with the interpreter across the corpus — [[Native Parity Gate]] (#956).
Schema-2 API index carries lifecycle — [[test/api-lifecycle]] checks shape, stability, `since`, `deprecated` and member lifecycle on the lifecycle fixture.
Every Std and Ark export carries since — [[test/api-since]] lists each non-derive export of both library roots that has no effective `since`, and fails on any.
`pudu api check` classifies changes against a baseline — [[test/api-check]] runs `api check --baseline` over the compat fixture and requires the exact findings and a failing verdict.

## Governance and algorithm

[[Refresh Installation Test]] checks optimized installation orchestration before compiler builds.

[[Application Layer Tests]] and [[Application Layer Gate]] check the application import graph
before builds, rejecting cycles, missing identities and upward architectural dependencies.

Build products are removed before the warning gate so Cabal cannot answer from an older object. The
optimized executable path is resolved once and passed to behavioral scripts, including [[Generated
Project Gate]]. Independent checks continue after one fails; the script exits unsuccessfully when
any gate failed.

[[Streaming Residency Gate]] runs the file-streaming readers on a small and a ten-times-larger input
against the same binary and requires the same peak, with a buffered control that must grow.

[[Live Lint Gate]] runs against that same optimized binary and proves failing findings, stable JSON,
safe fixing, compiler acceptance, and a clean second lint without modifying repository source.
[[Diagnostic Code Gate]] audits the intentional reuse of compiler warning identities by lint policy
and output instead of allowing a second, incompatible lint-only code vocabulary.

[[Atomic Permission Gate]] exercises both public atomic-write APIs through that same binary,
checking process-umask creation modes, existing-file modes, private scratch files, symlink
replacement, failure output, and temporary-file cleanup on POSIX systems.

The refusal audit runs as two gates: one checks that every explicit refusal branch in the
native compilation path is classified against the coverage ledger, and one checks the
scanner's own behavior — the branches it finds, the drift it reports and its command-line
contract. [[Native Refusal Audit]] · [[Native Refusal Scanner]] · [[Native Refusal Tests]]

## Parallel suite shards (#907)

The clean optimized build gate also builds the test suite, because `cabal.project` enables tests. The suite then runs as the built binary, once per shard, all shards at the same time: shard k of n runs with `PUDU_TEST_SHARD=k/n`, the selector CI uses, so every property runs in exactly one shard. n is `PUDU_GATE_SHARDS` when set, otherwise the number of online processors. Each shard writes its own log in a temporary directory; the gate fails when any shard fails and prints the failing shard's log path. The clean build is unchanged. Measured before this change: the single-process suite took 1,367 s of a 1,871 s gate run.

## Grill Log

- **Q:** Clean only the first `pudu-*` directory? **A:** No; clean every compiler
  and repository-test version root using `pudu-[0-9]*` and `pudu-tests-[0-9]*`.
  _Rationale:_ the broad first match can select tests and retain all compiler
  objects. Other dependency packages and source files remain untouched.
- **Q:** Change GHC options between build and test or invoke a different binary
  for documentation? **A:** No; test retains `-Werror` and documentation uses the
  already resolved optimized executable. _Rationale:_ changing configurations
  recompiles packages and breaks the gate's shared-binary evidence.

- **Q:** Stop after the first gate? **A:** No. _Rationale:_ one release run should expose every
  independent repair needed. _Rejected:_ fail-fast orchestration.
- **Q:** Let scaffold behavior live only in a manual command? **A:** No. _Rationale:_ onboarding is
  a production surface and distribution lookup differs outside the checkout. _Accepted:_ the
  generated-project workflow is mandatory in this gate.

Resolved Grill Log: every release-relevant boundary runs against the same freshly optimized binary,
including externally observable filesystem modes that portable permission booleans cannot prove.

- **Q:** Why shard processes instead of running properties on threads in one process? **A:**
  Properties change the working directory, environment and standard streams and compile into
  temporary paths; separate processes keep them isolated exactly as CI runs them. _Rejected:_ an
  in-process thread pool.
- **Q:** Why keep the clean build? **A:** It is what proves the gate compiled the tree it reports
  on; sharding only removes waiting, not checking. _Rejected:_ an incremental build in the gate.

## Desktop applications (#833)

[[Desktop Webview Gate]] checks the desktop modules, the bridge, generated TypeScript, signed
updates over HTTP and packages, and drives a live WebView on macOS when `PUDU_DESKTOP_DRIVE=1`.

## Referenced by

[[architecture/DELIVERY]] · [[Diagnostic Code Gate]] · [[Generated Project Gate]] · [[Streaming Residency Gate]] · [[Atomic Permission Gate]] · [[Pudu CLI]]

## Derive index contract (#458)

[[Derive Index Output Gate]] runs after documentation parity against the same freshly built executable.

Resolved Grill Log: local and integration delivery both exercise actual strategy output and public visibility.

## Archive notice verification (#509)

Run [[Package Binary Tests]] alongside the release-decision tests in local
gates, continuous verification and the release plan job. Preserve existing
checks and ordering. Resolved Grill Log: required archive notice/strip policy
must not depend on a manual-only test; this introduces no publication trigger
or compiler semantic change.
## Native presentation (#724)

[[Desktop Presentation Gate]] runs before the compiler build on supported hosts.
Resolved Grill Log: test the real view drawing boundary, reporting unsupported targets explicitly.
## Capsule support (#722)

[[Ark Ground Gate]] validates floor support and typed refusals.
Resolved Grill Log: verify the executable behavior and shipping before delivery.
## Swept movement (#720)

[[Ark Motion Gate]] validates query-driven sliding and typed refusals.
Resolved Grill Log: execute the focused gate beside the full compiler suite.
## Capsule cast contract (#716)

[[Ark Cast Gate]] runs with the optimized compiler. Resolved Grill Log: finite obstacle geometry
and explicit convergence failure require executable public-API coverage alongside the full suite.
## Character movement contract (#714)

[[Ark Character Gate]] runs against the optimized compiler. Resolved Grill Log: sweeps, corner
constraints and positioned type refusal must be exercised through the public library API.
## Qualified constructors (#717)

[[Qualified Variant Gate]] checks real aliased/imported constructor clients and positioned
negative cases. Resolved Grill Log: a silent error type is caught by wrong-result assertions.

[[Binary Facade Gate]] validates the shipped binary facade, protocol coexistence, typed refusal and archive. Resolved Grill Log: the new public library runs through the ordinary optimized CLI gate.
[[Bound Provider Gate]] executes generic provider selection across evaluator/cache modes.
Resolved Grill Log: selected result types and executed implementations must agree (#743).
[[Trait Provider Gate]] pins nominal trait selection and positioned wrong-result/ambiguity diagnostics. Resolved Grill Log: distinct provider results execute through the real CLI.

[[Canonical Owner Gate]] checks canonical same-named record dispatch and native factory identity.
Resolved Grill Log: run against the freshly built optimized compiler; preserve both evaluator and cache-mode coverage.

## Qualified concrete methods (#763)

Run the Qualified Record Method Gate against the optimized compiler after canonical owner validation.

Resolved Grill Log: known concrete identity, lexical admission, module-export priority and provider ambiguity must agree for called and retained methods. See [[Qualified Record Method Delivery]].

[[Sum Owner Gate]] covers positional canonical ownership after record and qualification checks.
Resolved Grill Log: source and native values must agree in both evaluators.

[[Swift Entry Points Test]] runs on macOS with `swiftc` and requires interpreted and native output to match, including the `E7022` refusal for a double release (#881). Other platforms skip it.

[[Ark Water Gate]] runs against the optimized compiler and validates actual wave-update modes. Resolved Grill Log: numerical physics evidence is independent of render snapshots.
