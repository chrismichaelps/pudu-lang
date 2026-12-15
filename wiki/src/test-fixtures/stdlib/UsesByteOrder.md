---
type: module
path: "@root/test-fixtures/stdlib/UsesByteOrder.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bytes, byte-order]
aliases: [Uses Byte Order]
grammar: "[[grammar/pudu]]"
---

# Uses Byte Order

## Purpose and interface

Executable fixture for `Std.ByteOrder`. Each numbered check adds one when it holds. It covers byte swaps at 16, 32, and 64 bits and their self-inverse, the network-order conversions `htons`, `ntohs`, `htonl`, and `ntohl` as round trips, big-endian and little-endian reads of 16, 32, and 64-bit values at fixed offsets in a byte array, and writes of big-endian values to exact byte arrays.

## Grill Log

- **Q:** Why are reads checked in both byte orders from the same array? **A:** The same four bytes give different numbers in the two orders. Checking both from one array shows that each reader uses its own order.

## Referenced by

[[00-INDEX]]
