---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_str.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, strings]
aliases: [VM String Kernels]
---

# VM String Kernels

## Purpose and interface

String kernels for the bytecode virtual machine: ASCII case folding, RFC 3986 percent-encoding,
substring search forward and backward, and counting of UTF-8 characters.

Every function follows one result contract:

- -1 means the input is already in its canonical form, so the caller needs no copy;
- -2 means the input has non-ASCII bytes that need full Unicode handling, which the caller performs;
- any other value is the length of the transformed UTF-8 written to the destination.

The percent-encoding table marks the RFC 3986 unreserved bytes: letters, digits, hyphen, period,
underscore and tilde.

## Grill Log

- **Q:** Why return -2 for non-ASCII input rather than handle it here? **A:** Case folding for
  non-ASCII letters needs the full Unicode tables, which this kernel does not carry.
- **Q:** Why a table for the unreserved bytes? **A:** One lookup per byte decides whether it passes
  through or is encoded.

## Referenced by

[[Backend Runtime]]
