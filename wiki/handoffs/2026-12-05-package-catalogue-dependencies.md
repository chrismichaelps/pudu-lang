---
date: 2026-12-05
topic: package-catalogue-dependencies
to_role: Reviewer
status: READY
tags: [handoff, website, packages]
---

# Handoff — package catalogues install their dependencies

Role: Implementer. Owned files: `website/scripts/generate-packages.mjs`,
`test/package-registry.py`, `wiki/src/website/scripts/generate-packages.md`,
`wiki/architecture/PACKAGES.md`, and `wiki/CHANGELOG.md`.

Branched from `origin/dev` at `89f4ec259`; PR #1132 merged to `dev` and closes #1131, and this
branch carries it to `main` for the next website build. The worktree is `pudu-site-014`.

## What changed

- A release snapshot that carries `pudu.lock` runs `pudu install --locked` before `pudu doc --json`
  and `pudu api --json`. The archive deliberately omits `deps/`, so a package whose source imports
  another package previously had no catalogue or declaration search facts. Packages with no lock
  skip installation.
- The installed `deps/` tree is removed after the catalogue is read, so the published snapshot
  keeps only the release's own files. A carried snapshot never offers `deps/` to `catalogueSources`
  either.
- `test/package-registry.py` adds `@alice/json-kit-extra`, a released package that imports
  `@alice/json-kit` and locks it. It asserts the catalogue names `wrapped`, the search facts survive
  a reused build, and no `deps/` reaches the snapshot.

## Evidence

- `python3 test/package-registry.py --pudu <0.1.4 darwin-arm64 binary>`: all package checks passed.
- `node --check website/scripts/generate-packages.mjs`: clean.
- `node --test website/scripts/catalog.test.mjs`: 4/4 pass.

## Why it matters

The deployed site is missing API references for `docgen`, `environment`, `fui`, `httpclient`, and
`mediator`. This fixes the generator for four of them; `fui` waits on its 0.1.4 attribute release
(PR chrismichaelps/pudu-lang-fui#20).

## Next action

Merge this pull request to `main`, then rebuild the website so the package pages carry the 0.1.1
releases of `environment`, `fui`, and `docgen` and the catalogues of `httpclient` and `mediator`.
