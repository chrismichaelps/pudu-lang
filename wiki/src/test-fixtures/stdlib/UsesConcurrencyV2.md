---
type: module
path: "@root/test-fixtures/stdlib/UsesConcurrencyV2.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, concurrency, channels]
aliases: [Uses Concurrency V2]
grammar: "[[grammar/pudu]]"
---

# Uses Concurrency V2

## Purpose and interface

Executable fixture for `Std.Channel`, `Std.Concurrent`, `Std.Concurrent.Coordinate`, and the concurrency type templates. It creates channels of each kind, tries a receive on an empty channel, sends and receives, uses a watch cell for its version and latest value, runs fair selection over two channels and over an array, reads a timer channel, combines channels with fan-in, a pipeline, a worker pool, and a fan-out with take, and checks a wait group refusing a zero add and a semaphore acquire and release. A type section declares message and job record types. `main` prints one summary line of the results and returns 0.

## Grill Log

- **Q:** Why is a zero add to the wait group checked? **A:** The fixture expects that call to return an error, and the printed summary records the outcome as a number, so a wait group that accepts zero shows up in the output.

## Referenced by

[[00-INDEX]]
