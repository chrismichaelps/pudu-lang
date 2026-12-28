---
type: module
path: "@root/test/Pudu/Backend/HostServicePrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Service Programs]
---
# Backend Service Programs

Export hostServicePrograms and standardInputPrograms: stream endpoints, gzip and bare streams, child
programs, time rendering and reading with stop requests, and secured
connections. Each is one program with the interpreter's output as its
expectation.

## Resolved Grill Log

No expectation holds a descriptor number, a port, a token another thread may
take first, a compressed byte run, or a library's own reason: a refusal that carries one is reduced to its kind inside
the program. Reads that depend on arrival are gathered to the end, and a wait
that must run out is bounded by a short budget. Secured connections are
checked without leaving the machine: closed tokens, spent budgets, a listener
that never answers and one that hangs up mid-handshake. A handshake that
succeeds needs a certificate the machine trusts, so it is evidence gathered
by hand against public hosts and recorded in [[Native Remaining Emission Delivery]], not a property. Programs here are not counted for allocations:
the counted harness links no system library.

The time-reading cases check both signs beyond the signed millisecond boundary, the largest
admitted magnitude, an invalid date, a large calendar date overridden by epoch seconds,
and offset adjustment with ties-to-even rounding. At the first instant outside the
carrier, require either the interpreter's exact wider value or the documented native
refusal. A truncated or saturated value cannot satisfy either outcome.

A parse-and-format program checks the maximum positive magnitude, large negative
instants, the minimum signed millisecond and a negative subsecond. Both the
civil time and floor-rounded epoch seconds must match the interpreter.

The epoch-seconds probe checks both carrier limits, including the negative second
whose fraction returns it to range, and the next rounded millisecond beyond
each limit.

Resolved Grill Log: standard-input fixtures carry the exact input bytes and
expected output, including growth past the initial buffer, embedded zero,
multibyte text, truncated encoding, and repeated refusal or end of input.
The native conformance harness supplies each byte stream to both engines.

Instants of magnitude 2^64 or more, from epoch seconds or a sixteen-digit year, refuse alike in both engines; zero-padded fields and long fractions read alike (#846).

The attempt cases read the traced builtin's answer as a pair. A failure answers its message with an
empty place, which is the answer of a run given no sources and of a native program; a finished action
answers `Ok`.

## Await program

The secured-connection program calls `tlsAwait` on a connection that is not open, with a zero budget, after `tlsPeer`. The expected text is updated to match.

## Grill Log

- **Q:** Why are stream endpoints and standard input read with stop requests? **A:** A stop request must end the read cleanly, so the programs check that a stopped read returns rather than hangs.
- **Q:** Why are gzip and bare streams both covered? **A:** A compressed stream and a plain stream take different read paths, so each is run.
- **Q:** What does the await program pin? **A:** The refusal of an await on a closed secured connection.

## Referenced by

[[Backend Native Tests]] · [[Native Host Services]] · [[Native Emission Coverage]]
