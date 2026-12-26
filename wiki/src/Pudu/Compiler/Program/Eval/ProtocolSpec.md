---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/ProtocolSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, protocol, evaluation]
aliases: [Protocol Evaluation Spec]
---
# Protocol Evaluation Spec

[[Uses Channel Wait]] requires exact zero after checking typed receive outcomes and payload
preservation. Resolved Grill Log: execute the public wrapper through the actual fixture runner.

[[Uses App Reload]] verifies the development middleware's exact responses and production inactivity.

[[Uses App Metrics Concurrent]] proves exact request observations under concurrent load.

[[Uses Resource Disposal]] proves typed disposal outcomes through both evaluators.

## Purpose and interface

Runs Pudu fixtures that exercise serialization, HTTP, networking, Lambda invocation, TLS, database
wire formats, and related standard-library protocols. Each fixture returns an exact assertion count;
the Haskell property reports a named counterexample when that count changes.

## Governance and algorithm

[[Database Savepoint Fixture]] runs the shipped scope helper against controlled protocol replies
and must return zero. It checks complete cleanup ordering, exact causes and bounded mark depth.

[[Uses Database Transaction Scope]] runs in the full suite with an exact zero result. It proves
transaction callback revocation and exclusive command admission against an explicit client seam.

[[Database Buffered Read Fixture]] runs the shipped session reader through exact transport
fragmentation, frame budget, coalescing and cleanup checks, with a required zero result.

The HTTP client fixture includes a loopback peer that sends a complete length-framed response and
keeps the connection open beyond the client's deadline. Success proves message framing, rather than
EOF, ends the response. The Lambda fixture checks request identifiers and response/error paths against
a local Runtime API implementation.

The YAML compact-sequence regression compares complete nested trees and succeeds only when
all checks run; its entry result is exactly zero. [[Uses Yaml Compact Sequence]] owns the cases.

[[Uses Yaml Quoted]] verifies escaped/doubled quotes, Unicode scalars, mapping/flow delimiters,
and exact typed failures at physical line numbers.

[[Uses Yaml Block]] compares complete scalar/list/mapping trees and checks literal/folded
paragraphs, indentation, physical final newlines, chomping modes and malformed indentation.

[[UsesHttpServerOpen]] returns exactly 14 assertions, and the protocol spec expects that exact count. It
keeps 40 quiet connections open beyond the server's 16 starting workers while another client is answered
within five seconds, then sends requests together and split across writes, and checks the framing of
bodiless, HEAD, 405 and refused-header answers over a loopback socket.

[[Uses Regex]] returns exactly 36 assertions, and the protocol spec expects that exact count. Cases 34 through 36 exercise `Regex.findAll` and `Regex.count`, so a change in how many matches either reports fails the count.

[[UsesFmtLaws]] returns exactly zero, the number of laws of shaping that fail over every body, width and the least `Int`.

## Grill Log

- **Q:** Accept any positive fixture count? **A:** No. _Rationale:_ a skipped branch could still look
  positive. _Rejected:_ loose lower bounds.
- **Q:** Use the public internet for framing regressions? **A:** No. _Rationale:_ a deterministic
  loopback peer controls both bytes and connection lifetime. _Rejected:_ provider availability in the
  release-blocking suite.
- **Q:** Why does the Bloom filter fixture expect 12?
  **A:** Two checks were added, for distinct counting and distinct probes.

- 2026-12-25 **Q:** Assert the open-connection server with its exact count? **A:** Yes, 14. _Rationale:_
  a server that serves only its starting workers, or that frames an answer differently, changes the
  count (#1366, #1367, #1368). _Rejected:_ a positive lower bound.

Resolved Grill Log: exact counts make every protocol assertion visible; the persistent-connection
case proves the production Lambda failure cannot regress silently.

## Referenced by

[[UsesHttpClient]] · [[Std Http Client]] · [[Std Http Server Lambda]] · [[UsesHttpServerOpen]]

## Bounded pool admission (#468)

[[Database Admission Fixture]] must return exact zero in the full suite after exercising the shipped capacity wait, close paths and configured connector. Its private [[Database Admission Transport]] supplies complete controlled replies; no remote service is required.

Resolved Grill Log: exact fixture outcome is mandatory and all started workers are joined and forgotten before an assertion reports failure.
