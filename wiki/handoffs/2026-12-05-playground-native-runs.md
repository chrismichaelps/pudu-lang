---
type: handoff
status: ACTIVE
issue: 1129
aliases: [Playground Native Runs]
---

# Playground Native Runs

Implementer owns #1129: the playground offers a program compiled to machine code, and only where bubblewrap isolates it. The language is untouched; the website's playground domain, sandbox, configuration, view, and script changed. Independent review and Forensic Guardian wiki-parity review are pending, and the PR is neither merged nor deployed.

## Scope

[[website Domain Playground]], [[website Service Playground]], [[website Service Playground Sandbox]], [[website Config]], [[website View Playground]] and [[website playground suite]]; `deploy/playground-runner.Dockerfile`.

## Owned files

- `website/src/Domain/Playground.pudu`, `Config.pudu`, `Service/Playground.pudu`, `Service/Playground/Sandbox.pudu`, `Service/Playground/Wire.pudu`, `View/Playground.pudu`
- `website/src/Test/Playground.pudu`, `website/src/Test/Application.pudu`
- `website/playground/sandbox.sh`
- `website/public/assets/playground/config/constants.js`, `features/run.js`
- `deploy/playground-runner.Dockerfile`

## Evidence

- `pudu check` over `website/src` reports no diagnostics.
- `pudu fmt --check website/src website/playground/examples` is clean.
- The eight website suites pass, 457 assertions; the playground suite grew from 80 to 84.
- `sandbox.sh --action run-native --isolation none` refuses with status 125 and the bubblewrap sentence.
- A real native run is exercised only by the runner image, which now carries `gcc` and `musl-dev`; no host without bwrap runs one.

## Known limits

The Vercel function is `confined` and carries no C compiler, so it must leave `PUDU_PLAYGROUND_NATIVE` unset (`off`). The setting only decides whether the control is offered; the sandbox refuses native runs on any host that does not isolate with bubblewrap.

## Exact next action

Build `deploy/playground-runner.Dockerfile` from this branch and post one `{"source": "...", "action": "native"}` request to its `/run`; the expected answer is the program's own output.

## Referenced by

[[handoffs/_MOC]] · [[website Domain Playground]] · [[website Service Playground]] · [[website Service Playground Sandbox]] · [[website Config]] · [[website View Playground]] · [[website playground suite]]
