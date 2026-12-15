---
type: module
path: "@root/test/c/pudu_sanitizers_test.c"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, c, sanitizers, native]
aliases: [Sanitizers Test]
---

# Sanitizers Test

## Purpose and interface

A stress harness built to run under address and undefined-behaviour sanitizers. It includes the system shim source directly and links the virtual machine kernel entry points from its translation units.

The harness:

- runs several worker threads that each perform 10,000 atomic fetch-adds on a shared counter
- sets and reads the thread error number per worker, and checks that the matching message string is non-empty
- reads a 64-byte sample as hexadecimal and checks its length
- drives the virtual machine's execution, escaping, sorting, and checksum entry points through their declared signatures

Failure is reported through `assert`.

## Grill Log

- **Q:** Why are the virtual machine entry points declared by hand rather than through a header? **A:** The harness needs only the signatures it calls, and declaring them here keeps the test independent of the internal layout of the kernel's header.
- **Q:** Why does each worker set a different error number? **A:** Alternating two codes per thread catches a shared error slot that one thread overwrites for another, which a single value would hide.

## Referenced by

[[00-INDEX]]
