---
type: module
path: "@root/website/scripts/dev.sh"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, scripts, development]
aliases: [Website Dev Script]
---

# Website Dev Script

Added in the video lessons work: `dev.sh` reads `PUDU_` settings from `website/.env` for any name the environment does not set, never the storage secret, and passes `--also website/lessons` to the dev command.

## Purpose and interface

Runs the site on the developer's machine and keeps every open page showing what is on disk. Saving a
Pudu source, documentation page, stylesheet, script, data file, or playground example restarts the site,
and open pages reload or take new styles in place.

Usage: `website/scripts/dev.sh`

Environment, all optional:

| Variable | Default | Meaning |
|----------|---------|---------|
| `PUDU` | `pudu` on PATH | The compiler the site runs with |
| `PUDU_SITE_PORT` | `8080` | Port to listen on |
| `PUDU_SITE_URL` | `http://localhost:$PUDU_SITE_PORT` | Site origin |
| `PUDU_PLAYGROUND_RUNNER` | `local` | Playground runs programs on this machine |
| `PUDU_PLAYGROUND_ISOLATION` | `none` | No namespace confinement for playground runs |
| `PUDU_PLAYGROUND_COMPILER` | the resolved compiler path | Compiler the playground uses |
| `PUDU_SITE_LOG_FORMAT` | `console` | Log format (`text` or `json` also accepted) |

## Algorithm

The script resolves the repository root from its own location and changes into it. It fails with a message
when the compiler cannot be found. It installs the site's packages with `install --locked` when
`website/deps` is missing. It then replaces itself with `run --watch`, passing `--also` for the docs,
pages, data, public, playground examples, and dev folders, and naming `website/src/Main.pudu` as the entry.

## Negative Logic (Prohibited Paths)

- The script does not deploy and does not write to the repository.
- It does not run the playground with isolation turned on. The default `none` is set here on purpose.

## Grill Log

- **Q:** Why does the playground run with isolation set to `none` by default? **A:** A developer's own
  machine usually cannot create the namespaces isolation needs, so the default would refuse every run.
- **Q:** Why does the script install packages only when `website/deps` is absent? **A:** The packages are
  locked in the site's lock file and fetched once; repeating the install on each start would be wasted time.

## Referenced by

website/_MOC
