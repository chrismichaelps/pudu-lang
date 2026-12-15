---
type: module
path: "@root/tools/pudu-js/bridge.test.mjs"
fidelity: Active
aliases: [Pudu JS Bridge Test]
tags: [module, test, desktop, javascript]
---
# Pudu JS Bridge Test

Runs [[Pudu JS Bridge]] in an isolated context with a recorded `fetch`: JSON and binary invocation
with the invoke key, null for empty answers, typed rejection from an envelope, an unreadable body
and a transport failure, listeners and `once`, a throwing listener that does not stop others,
ordered channel delivery and closing with the channel in its header, `emit` as the reserved
command, forwarded development errors with their position, and a frozen bridge without its key.

## Grill Log

- **Q:** Are authenticated native messages exposed with the view key? **A:** No; the test verifies that they carry the view key and origin without exposing the key on the public bridge.
- **Q:** Is a failing listener allowed to stop the others? **A:** No; a throwing listener does not stop the other listeners.

## Referenced by

[[Desktop Webview Gate]] · [[Desktop Webview CI]]

Resolved Grill Log: check window action payloads, drag-region exclusions and development-only
inspector shortcuts using recorded requests and native messages.

Resolved Grill Log: verify authenticated native messages contain the view key and origin without exposing the key on the public bridge.
