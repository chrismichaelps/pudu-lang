---
type: module
path: "@root/tools/pudu-js/bridge.d.ts"
fidelity: Active
aliases: [Pudu JS Bridge Declarations]
tags: [module, desktop, ipc, typescript]
---
# Pudu JS Bridge Declarations

The TypeScript surface of [[Pudu JS Bridge]]: `PuduErrorKind`, `PuduError`, `Channel<T>`,
`PuduEvent<T>`, `PuduBridge`, and the global `window.__pudu`. Every module `pudu desktop types`
writes begins with these declarations. A call's `channel` option asks only for the channel's `id`,
which is all the bridge reads, so a `Channel<number>` is accepted although `Channel` is invariant in
its message type. The file also declares `PuduIpcRecord`, `PuduNetworkRecord`, `PuduDevtools`, `PuduOs`, `PuduWindowState`, `PuduWindow`, and `PuduDrop`, which describe the window controls, the operating-system verification, and the development records.

## Grill Log

- **Q:** Must a channel argument carry the full typed channel? **A:** No; a call's channel option asks only for the channel's id, so a Channel of number is accepted although Channel is invariant in its message type.
- **Q:** Does state() return a live view? **A:** No; it documents last-observed snapshot semantics and requests a native refresh.
- **Q:** Is `programMs` a number or optional? **A:** It is `number | null`, present on every record and null when the answer did not report the program's time, so a reader never has to test for a missing key.

## Referenced by

[[Std Desktop Bridge]] · [[Std Desktop Ipc]]

The `verify(id, reason)` declaration asks the operating system to verify the person; the answer arrives as a `pudu:verified` event `{ id, outcome }` where outcome is `verified`, `cancelled`, `unavailable` or `failed`. See [[Std Desktop Auth]].

Resolved Grill Log: PuduWindow, PuduWindowState and PuduDrop describe the window controls and
events, preserving the existing generic invoke/channel contract.

Resolved Grill Log: `state()` documents last-observed snapshot semantics and requests a native refresh.
