---
type: module
path: "@root/examples/desktop/Notes/Main.pudu"
fidelity: Active
aliases: [Notes Desktop Example]
tags: [module, example, desktop]
---
# Notes Desktop Example

A complete desktop application: typed `save`, streamed `count`, raw `reverse`, and `checkpoint`
commands; a `saved` event; a capability in code that grants exactly those commands and denies
`admin:*`; its frontend in `frontend/` and packaging in `pudu-desktop.toml`. With
`NOTES_SELF_TEST` set, the page exercises every IPC path and the process exits with the result,
which the gate and the packaged app both use as their live check.

## Grill Log

- **Q:** Why grant exactly the listed commands and deny `admin:*`? **A:** The frontend gets least privilege: only the declared commands are granted, and the admin namespace is denied explicitly.
- **Q:** Why a self-test mode? **A:** With `NOTES_SELF_TEST` set, the process exits with the result of every IPC path. The gate and the packaged app both use that as their live check.

## Referenced by

[[Desktop Webview Gate]] · [[architecture/DESKTOP-WEBVIEW]]
