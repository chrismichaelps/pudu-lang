---
type: module
path: "@root/website/src/PlaygroundRunner.pudu"
fidelity: Active
tags: [website, playground, service]
aliases: [website PlaygroundRunner]
---
# Playground Runner Service

A standalone service (`/run`, `/assist`, `/health`) that runs programs through the bubblewrap sandbox for a site that does not run them itself. A `/run` body may carry an `arguments` line, which is checked by `Play.acceptWith` (at most 1000 characters) and passed to the program; the runner's remembered answers are keyed on it as well. It refuses to listen beyond loopback without a token and compares the token in constant time.

Resolved Grill Log: the reader name the site sends is believed only on a request that carried the token.

## Grill Log

- **Q:** Can the runner listen beyond loopback without a token? **A:** No; it refuses to listen beyond loopback without a token and compares the token in constant time.
- **Q:** Is the reader name from the site trusted on any request? **A:** No; it is believed only on a request that carried the token.

## Referenced by

[[website Site]]
