---
type: module
path: "@root/test/Pudu/Backend/ForeignPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Foreign Programs]
---
# Backend Foreign Programs

Export foreignSuccessPrograms, foreignRefusalPrograms and foreignModulePrograms (#850), with the callback, optional-handle, wide-callback, crossing and objectiveC program lists and their libraries. The success
program reaches the C library through `c` with Int32, Int64 and Float64
crossings and a renamed symbol; the refusals stop with E7015 for a library that
does not open (every candidate named, in order) and a symbol the library does
not export. The native harness compares each with the interpreter's bridge.

Resolved Grill Log: the corpus calls only the C library and names that cannot
exist, so it runs on any machine without building a library; every crossing
width, both float widths, Bool and a unit result were checked against a built
library by hand ([[Native Foreign Call Sites]]).

Text and lent bytes cross to the C library (`strlen`, `strchr`, `strnlen`, `memcmp`, `strerror`), and text holding a nought (E7017) and a missing text result (E7024) stop as the bridge does (#851).

Records come back by value from the C library (`div`, `ldiv`) (#852); record parameters, nested records, text fields and a missing text field were checked against a built library by hand.

## Handles (#853)

The success corpus uses a temporary C stream to exercise an owned handle in a
live call and release it through a status-returning function. A borrowed error
string is used as an opaque handle. Refusal programs cover null results
(E7020), use after release, double release, and release of a borrowed handle
(E7022). A missing release symbol (E7015) must take precedence over the null
result the producer would return. Two declarations of one C symbol exercise
distinct borrowed and owned wrappers. The differential harness compares output,
rendered diagnostics with their source spans, and exit status.

Resolved Grill Log: use libc so the corpus has no external library or display
dependency. An empty path makes `fopen` fail without touching any file. Use a
read-only status function for the borrowed-release refusal so an erroneous
dispatch is observable without freeing libc-owned storage.

## Resolved Grill Log for Apple conformance

Apple conformance cases cover an explicit pool drain, nested pools drained innermost first at exit, and a refused double drain. A block runs synchronously under `dispatch_sync`, and an escaping block runs under `dispatch_async` on a serial queue.

## Grill Log

- **Q:** Why reach the C library through the foreign call? **A:** The foreign path is the boundary most likely to mismatch types, so the program passes Int32, Int64 and Float64 values through it.
- **Q:** Why keep callbacks and optional handles in separate programs? **A:** Each one has its own failure mode, so separate programs keep a failure traceable to one feature.

## Referenced by

[[Backend Native Tests]] · [[Native Foreign Call Sites]]

## Scalar output slots (#854)

Resolved Grill Log: Compare a real libc scalar output slot and its written value with the interpreter.

A mutable loan passes a record field to a Pudu helper that writes an
exponent read from a foreign output slot. The interpreter comparison
checks that the ordinary loan writes the updated field back.

## Qualified module calls (#873)

`foreignModulePrograms` calls an exported foreign block through its module
name and an alias: integer and text crossings, an owned handle and its
release, matching the interpreter's bridge. Resolved Grill Log: the module
programs runner already compares several-module sources, so the case joins
[[Backend Module Programs]] rather than a second runner.

## Resolved Grill Log for C11 FFI conformance

Keep the native C fixtures and the interpreter-exported fixture signatures identical. Assert results for mutable runs, null versus empty pointers, transferred allocations, and retained callbacks.

## Resolved Grill Log for Foundation conformance

Exercise Foundation through its real framework. An alloc/init pair transfers its receiver, copy contributes a counted claim, and a stale receiver must fail before another send.

## Resolved Grill Log for Objective-C delegates

The NSNotificationCenter delegate conformance case runs in both the interpreter and generated C. Both paths must deliver the same notification to the same member.

## Callback values and entry results (#956)

Compare a returned token, direct and nested token rendering, equality of
copied and separately registered tokens, and the token's runtime kind in an
operator refusal.

### Resolved Grill Log

Each use follows normal callback registration.

## A callback at the bridge's declared width (#1028 audit)

`wideCallbackCaller` carries a C function that calls back once with the
context and thirty-one values, which is a foreign callback's whole declared
width: the declaration limit counts the context, so thirty-two written
parameters are admitted and thirty-three are not. The program registers a
closure that captures a value, so the native runtime passes the closure
environment beside the crossing values and its argument array is exactly as
wide as the fast path allows.

The answer is written down, not only compared: the host passes the values one
through thirty-one, the closure adds them and the value it captured, so the
expected output is `497`.

Resolved Grill Log: the boundary is proved by a program the checker admits,
not by a runtime refusal. The native build and the interpreter must answer the
same value, so a runtime that refused a width the checker allows would fail
here.

## First-class foreign crossings (#956)

Exercise stored, passed and qualified foreign functions, failure provenance
through a stored function, and the rendering and identity of a callback
constructor.

### Resolved Grill Log

Use the same checked signatures and crossing fixtures as direct foreign calls.
