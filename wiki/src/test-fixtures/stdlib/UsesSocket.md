---
type: module
path: "@root/test-fixtures/stdlib/UsesSocket.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Socket]
---

# Uses Socket

## Purpose and interface

What a lasting connection promises.

The check that matters most here is the one on the upgrade: a lasting connection is not subject to the rule that stops one site reading another's answers, so a server that upgrades whoever asks has given every site an authenticated connection to it.

Imports:

- `import Std.Bytes as ByteSeq`
- `import Std.Http as Http`
- `import Std.Http.Server.Route as Route`
- `import Std.Http.Server.Socket {Binary, Goodbye, NoKey, NotAnUpgrade, Ping, Pong, Text, TooLarge, Unmasked, WrongOrigin}`
- `import Std.Http.Server.Socket as Socket`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The value that proves this end followed the protocol, against the handshake the specification itself gives as an example.

## Referenced by

[[Std Bytes]] · [[Std Http]] · [[Std Http Server Route]] · [[Std Http Server Socket]] · [[Std Result]]
