---
type: module
path: "@root/test-fixtures/stdlib/UsesNet.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Net]
---

# Uses Net

## Purpose and interface

What a connection promises, checked by talking to a listener this program started rather than to anything outside the machine.

The listener binds port zero and asks which port it was given, so the fixture never picks a number something else may already hold. Everything runs on the loopback address, so this needs no network and reaches nothing.

Imports:

- `import Std.Bytes as ByteSeq`
- `import Std.Channel as Channel`
- `import Std.Concurrent as Concurrent`
- `import Std.Net {Closed, NetOperationTimedOut, Other}`
- `import Std.Net as Net`
- `import Std.Option as Option`
- `import Std.Process as Process`
- `import Std.Result as Result`

A listener is closed and its address is listened on again while a program started meanwhile still runs.

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** What the server saw, sent back over a channel: the server runs on another thread, and a closure cannot report by assigning to a variable outside itself.

## Referenced by

[[Std Bytes]] · [[Std Channel]] · [[Std Concurrent]] · [[Std Net]] · [[Std Option]] · [[Std Process]] · [[Std Result]]
