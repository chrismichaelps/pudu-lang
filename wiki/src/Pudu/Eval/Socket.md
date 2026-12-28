---
type: module
path: "@root/src/Pudu/Eval/Socket.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, network]
aliases: [Eval Socket]
---
# Eval Socket
## Purpose
Own one evaluation's TCP sockets and translate resolver/socket operations into typed evaluator outcomes.
## Interface
Listens, accepts, connects with an optional operation timeout, sends all bytes and receives bounded
chunks with the same option, half-closes, inspects peer/local port, closes one socket, and closes the
remaining sockets in that evaluation's store.
## Governance and algorithm
Opaque never-reused tokens preserve resource identity inside a store; resolver and socket exceptions
never cross the language boundary; send loops until complete and receive distinguishes EOF. Stores
are isolated per evaluation. A non-negative timeout interrupts DNS/connect/send/receive using the
host runtime's timer, reports the stable phrase `operation timed out`, and lets acquisition brackets
close any socket not yet installed in the store. A negative value retains the unbounded primitive
used by `Std.Net`'s low-level forms. A timed-out send or receive closes and forgets the endpoint:
the peer may already have received a prefix, so no later operation can safely resume that stream.

Listening under a watcher. When `PUDU_WATCH_LISTENERS` names a watcher's socket, `listenOn` asks it for the
listening socket of the host, port and index, and receives a descriptor for it through [[Eval Listener]];
the socket stays open between the starts of a watched program. Every socket this module opens is created
through `ownSocket` of [[Eval Listener]], so a started process holds no connection or address of this
program. The store records each token obtained that way under its host and port. A non-zero port this
evaluation is still listening on is not asked for again: it is opened directly and refused as it would be
without a watcher. Port zero is numbered by how many earlier requests this evaluation made for that host, so
each request is a separate socket. When the variable is unset, or the watcher cannot be reached, the socket
is opened here as before. A refusal from the watcher is reported as the failure of the listen.

## Wait without taking

`awaitOn` answers whether a read would answer now, within the stated milliseconds, and takes nothing. It
polls the descriptor for readability inside the budget. A wait that finds nothing leaves the endpoint as it
was, so a later read still sees every byte. A wait whose budget runs out answers `false`; a failed poll answers
a failure. It is the operation behind `Std.Net.awaitWithin`. A stream read or send whose time runs out closes the endpoint; this wait does not.

## Readability wait

`readableWithin` waits for a socket to have something to read within a budget and is exported. `awaitOn` uses it. A budget of zero is treated as one millisecond, so the wait looks once.

## Grill Log
- **Q:** Parse numeric addresses in Pudu? **A:** No. _Rationale:_ host resolution owns names, address
families, and machine configuration. _Rejected:_ one-write send; stale token reuse. - **Q:** Use one
process-global socket table? **A:** No. _Rationale:_ one program ending must not close another program's
listener. _Rejected:_ global teardown. - **Q:** Set a process-wide or socket-wide timeout? **A:** No.
_Rationale:_ one operation's budget must not alter another operation on the same runtime resource.
_Rejected:_ ambient timeout state. - **Q:** Catch every exception around a socket operation? **A:** No.
_Rationale:_ Ctrl-C delivered to a program blocked in accept came back as `Err(Other("user interrupt"))`,
and a serving loop would retry it. _Accepted:_ `trySynchronous` from [[Eval Io]] at every resolver, listen,
accept, connect, query, and close, so an interrupt stops the program; ten runs interrupted inside accept
each exited 130 within 80 ms. _Rejected:_ a local exception filter per module.
- **Q:** What does a zero budget do? **A:** It looks once. No budget at all is still long enough to look once.

## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Std Net]] · [[Eval Effect]] · [[Eval Listener]] · [[Native Host Sockets]]


## TLS and binary compression implementation contract

takeSocket atomically removes a plain socket token for exclusive transfer into TLS. The caller owns cleanup after transfer; old tokens cannot initiate further operations. Callers must not race upgrade with in-flight plain operations.

Resolved Grill Log: protocol bytes must remain bytes; verified transport cannot downgrade. Errors remain explicit and resource ownership transfers once. Implementation is code-only; no validation or readiness claim.

## Low-latency TCP socket configuration

TCP endpoints accepted via `acceptOn` and dialed via `connectToWithin` configure `TCP_NODELAY` (`Net.NoDelay = 1`) by default. This disables Nagle's algorithm, preventing the operating system TCP stack from withholding partial frames while waiting for delayed ACKs (the 1–2 ms latency penalty on loopback and interactive RPC/HTTP request-response exchanges). Non-TCP endpoints (such as Unix domain sockets) safely ignore options that do not apply to their address family.

Resolved Grill Log: interactive network protocols require immediate packet dispatch; buffering small response heads behind delayed ACKs degrades latency by orders of magnitude without improving loopback throughput.

