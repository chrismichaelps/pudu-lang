---
type: module
path: "@root/website/src/Config.pudu"
fidelity: Active
tags: [website, config]
aliases: [website Config]
---
# Website Config

Reads host, port, connection limit, catalogue path, package snapshot path (`PUDU_PACKAGES_PATH`), and documentation directory
(`PUDU_DOCS_PATH`, default `website/docs`) from environment variables with checked defaults and typed
errors.

Resolved Grill Log: malformed values fail startup rather than silently disabling a bound.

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
