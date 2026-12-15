---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_arena.h"
fidelity: Active
tags: [module, runtime, performance, vm, native]
aliases: [Pudu VM Arena]
---

# Pudu VM Arena

## Purpose and interface

The bump arena that holds the values a tagged region creates: record fields, array storage, map tables, and
string bytes. A region takes its memory from one arena, and the arena is never moved during a run, because
registers point into it. The header is included by [[pudu-vm-core]] and [[pudu-vm-map]].

## Allocation entry points

| Function | Start of the block | Top after the call | Use |
|---|---|---|---|
| `pudu_arena_alloc` | first 8-byte boundary at or after the top | start plus the size rounded up to 8 | aligned blocks: fields, slots, flags |
| `pudu_arena_bytes` | first 8-byte boundary at or after the top | start plus the exact length | string bytes |
| `pudu_arena_extend` | none; bytes go at the top | top plus the appended length | growing a string in place |
| `pudu_arena_copy_bytes` | aligned, as `pudu_arena_alloc` | aligned | copies of slices (UTF-8, HTML, HTTP, JSON) |

`pudu_arena_aligned_top` gives the first 8-byte boundary at or after the top. The top may be left unaligned by
string bytes, so every aligned allocation starts there rather than at the raw top.

`pudu_arena_extend` appends only when the given end is exactly the top and the bytes fit. It returns 0 in every
other case, and the caller then copies.

## Invariants

- Every block lies inside the arena, and no size computation can wrap: a request above the arena's remaining
  room returns NULL rather than overflowing.
- Only the bytes placed last can be extended. An end that is not the top is never extended.
- The top never moves backward except through a restore to an earlier mark.

## Dependencies and consumers

Included by [[pudu-vm-core]] and [[pudu-vm-map]]. The string concatenation handler in [[pudu-vm-core]] is the
caller of `pudu_arena_extend` and `pudu_arena_bytes`.

## Resolved Grill Log

Resolved 2026-12-15, refs #1212.

- **Q:** Why exact ends for string bytes and not rounded ends? **A:** With rounded ends, two strings sharing a
  prefix that differ by fewer than eight bytes would both look like they end at the top. Growing one would then
  overwrite the other. With exact ends only the bytes placed last can grow, and a name that shares their prefix
  keeps its own length and copies when it grows.

## Referenced by

[[cbits/_MOC]] · [[pudu-vm-core]] · [[pudu-vm-isa]] · [[VM-COVERAGE]]
