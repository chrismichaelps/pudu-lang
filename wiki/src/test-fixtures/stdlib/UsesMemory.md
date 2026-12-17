---
type: module
path: "@root/test-fixtures/stdlib/UsesMemory.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, memory]
aliases: [Uses Memory]
---

# Uses Memory

## Purpose and interface

Checks allocation through the resource trait, so either allocator can stand behind it. Covers alignment rounding, arenas that move forward, refusals when an arena is full, pools that reuse blocks, and blocks that address a buffer.

## Grill Log

- **Q:** Why do arenas refuse allocations larger than their rest? **A:** An arena only moves forward, so a request past its remaining space is refused rather than wrapped.

## Referenced by

[[00-INDEX]]
