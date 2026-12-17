---
type: module
path: "@root/test-fixtures/desktop/Updates.pudu"
fidelity: Active
aliases: [Desktop Updates Fixture]
tags: [module, test, desktop, updates]
---
# Desktop Updates Fixture

Publishes a signed beta release with a patch from the running version into `PROBE_DIR/serve`, then
against `PROBE_PORT`: a stable subscriber sees no update, a beta subscriber finds it after an
endpoint that answers `404`, the full and patched downloads both rebuild the release archive, a
download signed by an untrusted key is refused, a background worker reports the release found
and then ready with the verified archive, the install swaps the version, the first start is
pending and the second, unconfirmed, rolls back to the previous version.

## Grill Log

- **Q:** Why run the update path over a real local endpoint? **A:** The subscriber, signature, background download and rollback behavior exists only across the actual download and install path, so the fixture exercises that path.
- **Q:** Why must a download signed by an untrusted key be refused? **A:** An archive is installed only when its signature verifies against a trusted key.
- **Q:** Why is an unconfirmed start rolled back? **A:** A new version must confirm itself on start. The first start is pending, and the second unconfirmed start restores the previous version.

## Referenced by

[[Desktop Webview Gate]] · [[Std Desktop Update]]
