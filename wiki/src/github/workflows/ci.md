---
type: module
path: "@root/.github/workflows/ci.yml"
fidelity: Active
tags: [test, delivery]
aliases: [Pudu Continuous Verification]
---
# Pudu Continuous Verification

## Expanded native suite budget (#811)

Bound the full-suite step at 45 minutes. The prior 12-minute deadline
terminated an active expanded native corpus after output-mask failures.
Resolved Grill Log: this remains a finite hang bound, not a passing result;
all existing checks and strict descriptor observations remain mandatory.
Actual Linux completion must be observed before claiming hosted validation.

## Purpose and interface

[[Ark Assets Gate]] verifies checked CPU texture data and sampling before the higher engine gates.

[[Ark Build Gate]] runs last, cooking and loading packs end to end.

[[Ark Net Gate]] runs after UI, replaying packet loss, reordering and replication deltas.

[[Ark UI Gate]] runs after the game gate, driving widgets with recorded input.

[[Ark Game Gate]] runs after audio, driving the scene-stack loop and camera rigs headlessly.

[[Ark Audio Gate]] runs after animation, mixing spatial voices to PCM16.

[[Ark Animation Gate]] runs after physics, sampling and cross-fading joint poses.

[[Ark Physics Gate]] runs after render conformance, exercising physical scenarios and numeric
admission plus disjoint contact batching regressions against the optimized compiler.

[[Lanes Gate]] runs after the binary64 kernel gate, then [[Lane Collection Gate]].

[[Ark Math Gate]] and [[Ark Matrix Gate]] execute against the resolved optimized compiler path.
Resolved Grill Log: binary64 algebra/projection and nested shipping regressions run in CI.

[[Ark Layer Tests]] and [[Ark Layer Gate]] execute with the application graph checks before
compiler builds. Resolved Grill Log: engine layer contracts are enforced on integration requests.
[[Square Root Range Gate]] runs after the residency check against the resolved compiler path; its
optional timing mode is not a CI performance assertion. Resolved Grill Log: numeric boundary
regressions are repeatable and bit-exact, so they belong in CI rather than a manual run.

Verify development and production integration requests and branch updates. Compiler checks use
an optimized build and a shared executable path. The full suite, source formatting and acceptance,
documentation examples, website suites, package flows, sandbox refusal, diagnostics, release
selection, live language services, generated projects, API coverage and streaming residency retain
their existing obligations. The application graph model tests and actual library gate run before compiler builds.
[[Refresh Installation Test]] also runs before compiler builds, without installing a compiler.

## Resolved Grill Log

- **Q:** Make architectural validation a manual-only check? **A:** No; integration executes it.
- **Q:** Replace behavioral tests with a clean dependency graph? **A:** No; both remain mandatory.

[[Concurrent Release Gate]] runs after the residency gate.

## Desktop framework (#833)

The library job installs `rpm`, `nsis` and TypeScript and runs [[Desktop Webview Gate]], so every
package the framework writes is checked by the tool that installs it and the generated TypeScript
module type-checks. [[Desktop Webview CI]] drives the native adapters.

## Referenced by

[[Application Layer Gate]] · [[Repository Gates]]

## Derive index contract (#458)

[[Derive Index Output Gate]] runs against the built executable after documentation output checks, exercising root visibility, structured metadata, standard strategies and failure output.

Resolved Grill Log: command serialization is verified through the actual executable rather than only encoder properties.

## Archive notice verification (#509)

Run [[Package Binary Tests]] alongside the release-decision tests in local
gates, continuous verification and the release plan job. Preserve existing
checks and ordering. Resolved Grill Log: required archive notice/strip policy
must not depend on a manual-only test; this introduces no publication trigger
or compiler semantic change.
## Capsule support (#722)

[[Ark Ground Gate]] executes after build with the shared compiler.
Resolved Grill Log: verify the executable behavior and shipping before delivery.
## Swept movement (#720)

[[Ark Motion Gate]] checks bounded movement, callback failure and shipping.
Resolved Grill Log: use the same freshly built compiler as the other CLI gates.
## Capsule cast contract (#716)

[[Ark Cast Gate]] verifies closest witnesses, continuous casts, typed failure and shipping.
Resolved Grill Log: focused geometric coverage supplements the full compiler suite.
## Character movement contract (#714)

[[Ark Character Gate]] verifies capsule sweeps, final support, refusal and source shipping.
Resolved Grill Log: the focused gate remains mandatory alongside the full compiler suite.
## Qualified constructors (#717)

[[Qualified Variant Gate]] runs through the built compiler. Resolved Grill Log: imported path
checking must agree with executed constructor values and preserve visibility/shadowing refusals.

## Canonical owners and providers (#761)

Run bound-provider, canonical-owner, sum-owner, qualified-record-method and trait-provider CLI
gates against the same freshly built optimized executable. These existing local gates were absent
from hosted CI. Resolved Grill Log: their observable dispatch, pattern and cache regressions must
remain enforced after integration; preserve every existing workflow step. See [[Record Pattern Owner Delivery]].

[[Ark Water Gate]] runs with the other engine checks against the optimized compiler. Resolved Grill Log: both evaluator/cache paths and analytic wave errors remain integration requirements.

## Parallel jobs (#815)

One `build` job restores the cabal store (keyed by the cabal files) and the
build tree (keyed by commit, restored from the branch's or dev's latest),
compiles once with `-Werror` (the flag changes no generated code, so those are the binaries every job runs), and uploads the compiler and the test binary as one
archive so their execute bits survive. Every other job downloads it:

| Job | Runs |
| --- | --- |
| suite | six shards of the test binary, `PUDU_TEST_SHARD=k/6` |
| library | layers, API removals, owners, formatting, checking, documentation, Linguist, codes, release and archive policy |
| Ark | the Ark gates, with the toolchain for their `cabal sdist` |
| website | the website, package discovery, playground, registry and install gates |
| runtime | language server, watch, signals, bundles, runtime packs, foreign, service, scaffold, coverage, residency, concurrency, kernels, lanes, documentation site and derive index |

Resolved Grill Log: every step that ran before runs once, unchanged except
that `cabal run pudu` is the built compiler; a run takes as long as its
longest job instead of the sum of all of them. Recompilation in a restored
tree is decided by source hashes, so the cache never answers for a changed
file.

## Job placement fixes (#815)

- The Linguist check reads every Pudu source, the website's included, so it
  runs in the website job after `pudu install --locked`. In the library job
  the website's packages were absent.
- The suite job sets `PUDU_CC_TIMEOUT=600`. A conformance matrix's single
  entry body runs to thousands of C lines (#821), and a shared runner's GCC
  took longer than the two-minute default once. The limit bounds a hung
  compiler, not a correct translation.

## Markdown-only changes start no run

Pull requests and pushes whose every changed file is Markdown (`**/*.md`) are
ignored by both triggers. Such a pull request is merged into `dev` directly.

Resolved Grill Log: wiki and documentation pages cannot change the compiler,
its tests, or the website build, so a full run measures nothing. A change that
mixes Markdown with any other file still runs everything. _Rejected:_ skipping
individual jobs, which would leave required checks reporting success for work
they did not do.
