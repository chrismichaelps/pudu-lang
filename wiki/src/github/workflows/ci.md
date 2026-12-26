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

[[Lanes Gate]] runs after the binary64 kernel gate, then [[Lane Collection Gate]].
[[Square Root Range Gate]] runs after the residency check against the resolved compiler path; its
optional timing mode is not a CI performance assertion. Resolved Grill Log: numeric boundary
regressions are repeatable and bit-exact, so they belong in CI rather than a manual run.

Verify development and production integration requests and branch updates. Compiler checks use
an optimized build and a shared executable path. The full suite, source formatting and acceptance,
documentation examples, website suites, package flows, sandbox refusal, diagnostics, release
selection, live language services, generated projects, API coverage and streaming residency retain
their existing obligations. [[Refresh Installation Test]] also runs before compiler builds, without installing a compiler.

## Resolved Grill Log

- **Q:** Make architectural validation a manual-only check? **A:** No; integration executes it.
- **Q:** Replace behavioral tests with a clean dependency graph? **A:** No; both remain mandatory.

[[Concurrent Release Gate]] runs after the residency gate.

## Mobile handlers

The step `Verify both mobile hosts serve or refuse every request` runs [[Mobile Handlers Gate]]
before the generated-project step.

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
## Qualified constructors (#717)

[[Qualified Variant Gate]] runs through the built compiler. Resolved Grill Log: imported path
checking must agree with executed constructor values and preserve visibility/shadowing refusals.

## Canonical owners and providers (#761)

Run bound-provider, canonical-owner, sum-owner, qualified-record-method and trait-provider CLI
gates against the same freshly built optimized executable. These existing local gates were absent
from hosted CI. Resolved Grill Log: their observable dispatch, pattern and cache regressions must
remain enforced after integration; preserve every existing workflow step. See [[Record Pattern Owner Delivery]].

## Parallel jobs (#815)

One `build` job restores the cabal store (keyed by the cabal files) and the
build tree (keyed by commit, restored from the branch's or dev's latest),
compiles once with `-Werror` (the flag changes no generated code, so those are the binaries every job runs), and uploads the compiler and the test binary as one
archive so their execute bits survive. Every other job downloads it. The build job's `Verify canonical owners and method providers` step includes `test/qualified-variants.mjs`, and its `Verify the compiler ships only the Std namespace` step runs `node test/shipped-namespaces.mjs "$PUDU"`. The `runtime` job's `Verify pudu fmt keeps the files it cannot read` step runs [[Format Command Gate]].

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

## Build output contract

The runtime job runs [[Build JSON Gate]] after the bundle gate, so every build artifact and failure
path is checked against the final compiler binary.

Resolved Grill Log: the JSON contract is a CLI surface, so it belongs beside the existing build
gates, where a change to a build path is caught by the same run that builds it.

## Markdown-only changes start no run

Pull requests and pushes whose every changed file is Markdown (`**/*.md`) are
ignored by both triggers. Such a pull request is merged into `dev` directly.

Resolved Grill Log: wiki and documentation pages cannot change the compiler,
its tests, or the website build, so a full run measures nothing. A change that
mixes Markdown with any other file still runs everything. _Rejected:_ skipping
individual jobs, which would leave required checks reporting success for work
they did not do.

## Catalogue batches

The website job runs [[Catalogue Normalizer Tests]] after the syntax-parity
check, so batch pairing, version agreement, deduplication, and the single-pair
package interface stay enforced without compiling the whole library.

Resolved Grill Log: catalogue batching is website infrastructure, so its test
belongs with the website scripts, where the normalizer it covers lives.

## Package index retries (#1207)

- The `build` job's `cabal update` step retries after 20 seconds and then 60 seconds when the package index mirror refuses a request with 403. A third refusal fails the job. Signature checks on the index are unchanged.

## Run concurrency (#1321)

The workflow holds one concurrency group per pull request. A new push to the pull request cancels the run of the commit it replaces, so replaced runs no longer queue macOS machines. Runs for `dev` and `main` use their own group and are never cancelled by this rule.

Resolved Grill Log: **Q:** Stop replaced runs on `dev` as well? **A:** Rejected. Each merge into `dev` must keep its own result, so `dev` runs are never cancelled.
