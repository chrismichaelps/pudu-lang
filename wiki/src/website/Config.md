---
type: module
path: "@root/website/src/Config.pudu"
fidelity: Active
tags: [website, config]
aliases: [website Config]
---
# Website Config

Reads host, port, connection limit, catalogue path, package snapshot path (`PUDU_PACKAGES_PATH`), and documentation directory
(`PUDU_DOCS_PATH`, default `website/docs`), and blog directory (`PUDU_BLOG_PATH`, default `website/blog`) from environment variables with checked defaults and typed
errors.

Resolved Grill Log: malformed values fail startup rather than silently disabling a bound.

Added in the video lessons work: `PUDU_LESSONS_PATH` (default `website/lessons`), `PUDU_RECORDINGS_PATH` (default `website/data/lessons.json`) and `PUDU_MEDIA_URL`. The media address must begin with `https://` or `http://`, or be left empty, and is kept without a trailing slash. An empty address makes each lesson page show its text without a video.

## Playground settings

`loadPlayground` reads the runner, token, sandbox script, compiler, library, workspace, isolation
(`bwrap`, `confined`, or `none`), native offer, memory, source, run, and output limits, the rate limits,
tracked clients, cache entries, concurrency, and the runner's listen address. `RUNNER_OFF` (`off`) is the
default runner; `RUNNER_LOCAL` (`local`) runs programs in the site's own process. A runner that is an
address must have `PUDU_PLAYGROUND_TOKEN` set.

`loadServing` is the variant the serverless function uses. A playground that cannot be configured is
switched off with `switchedOff` and its reason returned beside the settings, so search still serves.
`switchedOff` is also the default playground: runner off, `bwrap` isolation, examples read from
`PUDU_PLAYGROUND_EXAMPLES`.

Each whole-number setting is listed once with its default and bounds, in `SITE_NUMBERS` and
`PLAYGROUND_NUMBERS`, and one rule is built from each row.

## Every wrong setting at once

Settings are read as written and checked by `pudu-lang-validator` rules — whole numbers within their
bounds, an `https://` or `http://` origin, a known runner, isolation, log level, and log format, and a
token beside a runner's address — and `load` refuses startup with `SettingsInvalid` naming every wrong
site and playground setting together. `log` carries `PUDU_SITE_LOG_LEVEL` (default `information`),
`PUDU_SITE_LOG_FORMAT` (`text`, `console`, or `json`), and whether the level was set.

`PUDU_PLAYGROUND_NATIVE` (`on` or `off`, default `off`) is the operator's statement that the playground's
runner compiles programs to machine code: it offers the native control to readers. Turn it on only where
programs run isolated with bubblewrap and the image carries a C compiler — the Vercel function and any
host without namespaces must leave it off, and a runner that cannot honour it refuses native runs in
place of running one unisolated.

Resolved Grill Log: an operator fixes a deployment in one pass rather than one variable per restart.

## Grill Log

- **Q:** What happens to malformed settings? **A:** Startup fails with SettingsInvalid naming every wrong setting together, rather than silently disabling a bound.
- **Q:** Is the playground enabled by default? **A:** No; the runner is off unless set, because the machine it runs on is the one programs reach.
- **Q/A (#1129):** the native offer is a setting rather than a fact the site asks the runner for, because a wrong answer to a capability question is an unsafe default and the sandbox refuses natively on any host that cannot isolate — the setting only decides whether the control is offered, never whether a program runs.

## Referenced by

[[website Site]]
