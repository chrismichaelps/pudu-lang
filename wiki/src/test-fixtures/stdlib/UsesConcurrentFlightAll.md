---
type: module
path: "@root/test-fixtures/stdlib/UsesConcurrentFlightAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Concurrent Flight All]
---

# Uses Concurrent Flight All

## Purpose and interface

The fixture's `main` returns the count of held assertions about [[Std Concurrent Flight]]. A latch holds the
first run while it is asked about, so no fact depends on thread timing.

Covers: concurrent callers run the work once, a later call runs again, a crash reaches every caller, `forget`,
and a cancelled follower.

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Each fact is a call whose answer the module
  defines, and the count drops when an assertion is removed, so the spec fails.

## Referenced by

[[Std Concurrent Flight]] · [[Library Spec]]
