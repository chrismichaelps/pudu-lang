---
type: module
path: "@root/src/Pudu/Eval/Tls.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, network, security]
aliases: [Eval Tls]
---
# Eval Tls
## Purpose
Hold secured connections for one evaluation and move bytes across them.
## Interface
A store created and closed per run, with connect, send, and receive carrying optional operation
timeouts, plus peer name and close over tokens the program holds.
## Governance and algorithm
The handshake is performed by a reviewed implementation rather than written here. What this module
owns is the part that must not be defaulted: verification on, the system trust store as the source
of authority, the caller's own name as the name to prove, and a strong cipher selection. The socket
beneath a connection is kept so closing releases both; the protocol's goodbye is sent before the
socket closes, so a far end learns the connection ended rather than inferring it from silence it
cannot distinguish from an attacker cutting the line.

A non-negative timeout interrupts resolution, TCP connection, handshake, send, or receive and
reports the stable phrase `operation timed out`, which `Std.Tls` classifies as
`TlsOperationTimedOut`; a negative value retains the unbounded primitive.
The socket acquisition is bracketed until the handshake succeeds, so timeout or verification failure
cannot leave an untracked descriptor behind. Timed send/receive invalidates the connection because
interrupting a TLS record leaves protocol state indeterminate. Deadline-bounded close attempts the
protocol goodbye only within its remaining budget, then closes the socket unconditionally.
Host failures and every quiet cleanup go through `trySynchronous` from [[Eval Io]], so an interrupt
during a handshake, a read, or a close stops the program instead of being reported as a failure.
Every socket beneath a connection is made through `ownSocket` of [[Eval Listener]], so a started process
holds no connection or address of this program.

## Negative Logic (Prohibited Paths)
- No parameter, environment variable, or code path that weakens or skips verification.
- No token reuse: a closed connection's token never names a later one.
## Awaiting arrival

`awaitTls` reads the secured connection's socket through `readableWithin` and takes nothing. What arrives may be the protocol's own message, such as the far end's goodbye.

## Grill Log
- **Q:** Implement the protocol in Pudu, as SHA-256 is? **A:** No. _Rationale:_ a digest is checkable
  against published vectors; a handshake that omits a check produces no wrong answer to check.
  _Rejected:_ a Pudu implementation; an unreviewed one behind a foreign boundary.
- **Q:** Catch the timer's interruption inside the handshake? **A:** No. _Rationale:_ the timer must
  observe its own interruption to classify it as a timeout; an outer exception translation handles
  other host failures. _Rejected:_ wrapping the raw handshake in a broad inner catch.
- **Q:** Can the awaited arrival be protocol data rather than application data? **A:** Yes. The arrival may be the protocol's own, such as the far end's goodbye.

## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Std Tls]] · [[Eval Socket]]


## TLS and binary compression implementation contract

upgradeTlsWithin consumes a plain socket, verifies the named host using system trust and TLS 1.2/1.3, registers the secured token under masked ownership transfer, and closes on handshake failure or timeout. No plaintext fallback. Implicit connect uses the same handshake parameters.

Resolved Grill Log: protocol bytes must remain bytes; verified transport cannot downgrade. Errors remain explicit and resource ownership transfers once. Implementation is code-only; no validation or readiness claim.
