---
type: module
path: "@root/lib/Std/Http/Server/Talk.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, websocket, live]
aliases: [Std Http Server Talk]
---
# Std Http Server Talk
## Purpose
Run a WebSocket conversation from a route: the route answers with a conversation, and the server runs it once
the handshake is sent.
## Interface
`over(request, origins, run)` answers an upgrade with a conversation. `asked(wire, run)` runs the conversation of the
side that opened it, over a connection whose handshake is already done. `Talk` is one open conversation, and
`Conversing` is what it does: `receive`, `say`, `send` and `end`. `Message` is a whole message from the other side,
either `Text` or `Binary`.
## Governance and algorithm
`over` checks the handshake against the origins given. A request with no `Origin` header is accepted, since a
browser always sends one, so an absent origin means the request did not come from a page. A request from an
origin not listed is answered 403. A request that is not an upgrade is answered 426, with `Upgrade: websocket`
and `Sec-WebSocket-Version: 13`. A malformed handshake is answered 400. An accepted handshake is answered 101
with the accept key, and the conversation runs after the head is sent. The origin list is a required argument,
so a route cannot open a conversation without naming who may use it.

The side that accepted the handshake reads masked frames and sends unmasked ones. The side that opened the conversation,
through `asked`, sends each frame masked with four random bytes and reads unmasked frames.

Inside `receive` the conversation answers pings with pongs and ignores pongs. Fragments are joined into one
message, and that is the only place where they are joined, so one thread has to keep receiving. A message is
refused above 1 MiB, and a message made of more than 128 fragments is refused. A close frame from the client
ends the conversation.

A ping is sent after 30 s of silence, and a peer silent for 60 s is taken to have left and the conversation
ends. Each read waits 500 ms through the connection's wire and then checks whether the server is stopping.
When the server stops, the conversation closes with 1001 and the reason `the server is stopping`.

Endings come from a table keyed by `EndingKind`: `Finished` (1000), `Leaving` (1001), `Malformed` (1002) and
`TooLarge` (1009). `end(code, reason)` sends a close frame once; later calls do nothing. A write that fails
marks the conversation over, and every later send answers an error.

## Grill Log
- **Q:** Make the origin list optional? **A:** No. _Rationale:_ a WebSocket opened by a page carries the viewer's
  cookies and is not subject to the rule that stops one site reading another's answers, so a server that accepts
  any origin lets every site open an authenticated conversation to it. See [[Std Http Server Socket]]. _Rejected:_
  an open default.
- **Q:** Wait with a plain read? **A:** No, `Std.Net.awaitWithin` is used. _Rationale:_ a read whose time is spent
  closes the connection, so a quiet conversation would be cut. `awaitWithin` waits for something to read without
  taking it and leaves the connection open when time runs out, so the conversation can stay silent for as long as
  the pings allow.
## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Socket]] · [[Std Http Server Deliver]] · [[Std Http Server Flow]] · [[Std Http Server Route]] · [[Std Net]]
