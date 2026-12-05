---
type: module
path: "@root/test/build-json.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, cli, build, json]
aliases: [Build JSON Gate]
---

# Build JSON Gate

## Purpose and interface

`node test/build-json.mjs <pudu>` builds temporary programs and requires every
`pudu build --json` path to write exactly one JSON document to standard output.
The optional executable path defaults to `pudu`.

## Contract

- A default bundle build carries `status: "ok"`, a `target`, a `modules` count,
  and the `Parse & typecheck` and `Write bundle` stages; the artifact runs.
- A native executable build carries the same document shape, including the
  `Compile native executable` stage, and the artifact runs. The native closing
  sentence must not follow the document.
- A bundle attached with `--runtime` carries the same document shape and runs.
- The human path still prints its one-line `<target> (N modules)` summary.
- A bundle build with a type error and a native build with a type error each
  write one `status: "error"` document with a failed stage, put the diagnostic
  on standard error, exit nonzero, and leave no artifact.
- A build refused before it began writes one `status: "error"` document naming
  the refusal, with no stages, and exits nonzero. The refusals are `--native`
  with `--runtime`, `--app` without `--native`, an unknown native target, an
  unknown host target, `--runtime` with `--target`, and an unknown option on
  `pudu ios build` and `pudu android build`.
- The human path refuses in words alone: the reason goes to standard error and
  standard output stays empty.

## Negative Logic

- Standard output is parsed with `JSON.parse` directly; trailing human text is a
  failure, not something the test strips.
- A successful exit with an unparsable document is a failure even when the
  artifact itself runs.
- An empty standard output on a refused build is a failure: the caller is
  reading that stream for a JSON parse.

## Grill Log

- **Q:** Check only a successful bundle build? **A:** No. _Rationale:_ the
  defect was a flag accepted and ignored, and a failure path that writes human
  text to standard output is the same contract broken later. _Accepted:_ bundle,
  native, runtime-attached, human, and failed builds in one gate.
- **Q:** Refuse `--json` without `--native` instead? **A:** No. _Rationale:_ the
  flag is documented for `pudu build`; a CI job should not need a second output
  mode for the default artifact. _Rejected:_ a refusal that leaves the
  documented option unusable.
- **Q:** Check a refusal that happens before the build begins? **A:** Yes.
  _Rationale:_ the flag was accepted, so the caller is reading standard output
  for a JSON parse; an empty stream there is a parse error standing where an
  outcome should be. _Rejected:_ a gate that proves only the paths that reach
  the compiler.

## Referenced by

[[src/_MOC]] · [[Pudu CLI]] · [[Pudu CLI Progress]]
