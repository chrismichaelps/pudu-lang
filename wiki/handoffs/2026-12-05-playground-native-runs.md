---
type: handoff
status: ACTIVE
issue: 1129
aliases: [Playground Native Runs]
---

# Playground Native Runs

Implementer owns #1129: the playground offers a program compiled to machine code, and only where bubblewrap isolates it. The language is untouched; the website's playground domain, sandbox, configuration, view, and script changed. Merged as PR #1130 (`46bb8059d`) and deployed to production under the owner's direction; independent review and Forensic Guardian wiki-parity review did not complete before the merge, and the runner-image native run is still the outstanding evidence.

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
- Merged as `46bb8059d` (PR #1130) and deployed to https://www.pudu-lang.org (`dpl_6eBHnaDYGLJPAyxAddBYK2u4rYPv`). The live bundle carries `native` in `constants.js`; the playground page offers no native control (`PUDU_PLAYGROUND_NATIVE` unset, `confined`); a native API request answers 422 with the bubblewrap refusal; an interpreter run answers `hello from deployed production`.

## Known limits

The Vercel function is `confined` and carries no C compiler, so it must leave `PUDU_PLAYGROUND_NATIVE` unset (`off`). The setting only decides whether the control is offered; the sandbox refuses native runs on any host that does not isolate with bubblewrap.

## Exact next action

Build `deploy/playground-runner.Dockerfile` from `main` and post one `{"source": "...", "action": "native"}` request to its `/run`; the expected answer is the program's own output.

## Referenced by

[[handoffs/_MOC]] · [[website Domain Playground]] · [[website Service Playground]] · [[website Service Playground Sandbox]] · [[website Config]] · [[website View Playground]] · [[website playground suite]]
