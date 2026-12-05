---
date: 2026-12-05
topic: build-json-refusal
to_role: Reviewer
status: READY
tags: [handoff, cli, tooling, json]
---

# Handoff — A refused `pudu build --json` answers with a document

Role: Implementer. Owned files: `packages/pudu/v0.1/app/Main.hs`,
`packages/pudu/v0.1/src/Pudu/Cli/Progress.hs`, `test/build-json.mjs`,
`website/docs/25-tooling.md`, `wiki/src/Pudu/Cli.md`, `wiki/src/Pudu/Cli/Progress.md`,
`wiki/src/test/build-json.md`, and `wiki/CHANGELOG.md`.

The worktree is `pudu-regex-mobile` on `fix/build-json-refusal`, branched from `origin/dev` at
`975ec4165`, which already carries #1122, #1123, and #1124.

## What changed

`pudu build --json` answered with a document when the build began and when it failed, but not when
it was refused before it began. The refusals wrote a sentence to standard error and exited nonzero,
leaving standard output empty — and standard output is the stream the caller is parsing for JSON. A
CI job reading it got a parse error where the outcome should have been, and the reason for the
refusal was on the other stream.

Now every refusal writes one `status: "error"` document naming the refusal, with no stages, and
exits nonzero:

- `--native` together with `--runtime`;
- `--app` without `--native`;
- an unknown `--target`, native or host;
- `--runtime` together with `--target`;
- an unknown option on `pudu ios build` and `pudu android build`.

The reason is still on standard error, so the human path refuses in words alone: the document
belongs to the JSON path and the terminal belongs to a person.

[[Pudu CLI Progress]] writes every document — the pipeline's success, the pipeline's failure, and the
refusal — with one encoder, so the shape, the escaping, and the order of the fields cannot drift
apart between them.

## Evidence

| Gate | Result |
| --- | --- |
| `cabal build exe:pudu` | clean, no warnings |
| `node test/build-json.mjs` | bundle, native, runtime-attached, human, both failures, and seven refusals |
| `node test/runtime-pack.mjs` | both host targets, an unreachable server's error document |
| `node test/build-bundle.mjs`, `node test/scaffold.mjs` | pass |

## Review notes

- The refusal document's `elapsedSeconds` is `0.0` and its `stages` is empty: no stage began, and
  the document says so rather than inventing one.
- `pudu ios run --json` writes the build's document and then installs and launches; if the install
  fails after a successful build, the document says the build was `ok` and standard error says the
  install failed. That is honest: the build succeeded and the launch did not.
- No semantic, ABI, or public API change beyond the CLI's output shape.

## Next action

One exact next action: review and merge the pull request for this branch against `dev`.
