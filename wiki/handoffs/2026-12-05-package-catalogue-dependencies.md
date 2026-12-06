---
date: 2026-12-05
topic: package-catalogue-dependencies
to_role: Reviewer
status: COMPLETE
tags: [handoff, website, packages]
---

# Handoff — package catalogues install their dependencies

Role: Implementer. Owned files: `website/scripts/generate-packages.mjs`,
`test/package-registry.py`, `wiki/src/website/scripts/generate-packages.md`,
`wiki/architecture/PACKAGES.md`, and `wiki/CHANGELOG.md`.

Branched from `origin/dev` at `89f4ec259`; PR #1132 merged to `dev` and closes #1131, PR #1134
carried it to `main`, and the site was rebuilt and deployed on 2026-12-05. The worktree is
`pudu-site-014`.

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
- CI on #1134: build, six suite shards, and the library, website, package, runtime, and tooling
  gates all pass.

## Deployment (2026-12-05)

The site was rebuilt and deployed to `https://www.pudu-lang.org`. The build wrote nine packages
from GitHub, three refreshed and six reused, and every one now carries an API catalogue:

| Package | Latest | Catalogue entries |
| --- | --- | --- |
| `pudu-lang-docgen` | 0.1.1 | 428 |
| `pudu-lang-environment` | 0.1.1 | 111 |
| `pudu-lang-fui` | 0.1.1 | 929 |
| `pudu-lang-httpclient` | 0.1.1 | 390 |
| `pudu-lang-log` | 0.1.0 | 408 |
| `pudu-lang-mcp` | 0.1.2 | 221 |
| `pudu-lang-mediator` | 0.1.0 | 212 |
| `pudu-lang-resilience` | 0.1.0 | 341 |
| `pudu-lang-validator` | 0.1.1 | 175 |

No `deps/` tree reached the published snapshot. The playground still offers no native control, and a
native request is still refused with 422, so production stays interpreter-only.

## Why it matters

The deployed site was missing API references for `docgen`, `environment`, `fui`, `httpclient`, and
`mediator`. The generator fix answers the four dependent packages; `fui` answered with its 0.1.4
release, which declares the `token(Str)` attribute its derive reads.

## Next action

None: the catalogues are live. A later package release needs a new site build to reach the pages.
