---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Progress.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, packages, progress]
aliases: [Pudu CLI Progress]
---

# Pudu CLI Progress

## Purpose and interface

`startDisplay verbosity` answers a `Display` whose `displayProgress` counts events into a `Tally`. For an interactive stderr at normal verbosity a ticker redraws one live line every 80 ms — spinner, phase (`Resolving` with fetched and cached counts, then `Installing n/total` with copied and up-to-date counts), what is in flight, and elapsed time. `stopDisplay` erases the line and answers the tally for the lasting report. `Verbose` prints each event as a timed line; `Quiet` shows nothing. `painter` colours added, removed, changed, dim, and strong text only for a terminal stdout without `NO_COLOR`. `milliseconds` renders a duration as `412ms` or `1.3s`.

See [[architecture/PACKAGES]].

## Build pipeline

`startBuildPipeline name target total` renders the human build pipeline on standard error.
`startBuildPipelineJson name target total` renders the same ordered stages as one JSON document on
standard output and suppresses every human line. `startPipelineStep`, `finishPipelineStep`,
`failPipelineStep`, and `runPipelineStep` record each stage; `finishBuildPipelineWith` writes the
success document or the human summary. `finishBuildPipelineFailed` writes the failure document with
`status: "error"`, the summary, the elapsed seconds, and the stages that completed. `writeBuildRefusal`
writes the document for a build refused before it began: the same `status: "error"` shape, the reason
as the summary, and no stages, because none began. Both documents share the same stage encoding, so
[[Pudu CLI]] can use the pipeline for native and bundle builds without maintaining two output shapes.
Every string is JSON-escaped, including control characters in a target path, so a path cannot make the
document unparsable.

One encoder writes every document — the pipeline's success, the pipeline's failure, and the refusal —
so the shape, the escaping, and the order of the fields cannot drift apart between them.

See [[architecture/PACKAGES]].

## Grill Log

- **Q:** Where does structured build output go? **A:** Standard output, one JSON document; JSON mode
  suppresses the live progress, and warnings and diagnostics stay on standard error. _Rationale:_ a
  CI parser reads one stream and a person still sees the diagnostics. _Rejected:_ JSON lines mixed
  with progress on one stream.
- **Q:** Does a failed build emit JSON? **A:** Yes, one `status: "error"` document with the stages
  reached. _Rationale:_ the outcome stays machine-readable and the exit status still fails the
  job. _Rejected:_ leaving standard output empty on failure.
- **Q:** Does a build refused before it began emit JSON? **A:** Yes, one `status: "error"` document
  naming the refusal, with no stages. _Rationale:_ the `--json` flag was accepted, so the caller is
  reading standard output for a JSON parse; an empty stream there is a parse error standing where an
  outcome should be. _Rejected:_ writing nothing on standard output and leaving the caller to
  discover the refusal from the exit status alone.

- **Q:** Live line on stdout? **A:** On stderr. _Rationale:_ stdout keeps only the lasting summary, so a redirected report is clean. _Rejected:_ interleaving redraws with the report.
- **Q:** Redraw when stderr is not a terminal? **A:** No. _Rationale:_ carriage returns fill a CI log. _Rejected:_ always animating.

Resolved Grill Log: install progress behaviour is covered by `test/Pudu/PackageSpec.hs`; build document shape and failure output are covered by [[Build JSON Gate]] and [[Runtime Pack Gate]].

## Referenced by

[[Handoff — `pudu search` guard, `pudu build --json`, and catalogue batching]] · [[Handoff — A refused `pudu build --json` answers with a document]] · [[Pudu CLI]] · [[Build JSON Gate]]
