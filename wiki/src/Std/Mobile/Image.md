---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Image.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, image]
aliases: [Std Mobile Image]
---
# Std Mobile Image

## Purpose and interface

Remote image cache prefetching and sRGB image tinting for mobile image views on iOS and Android.

Exports:
- `prefetch(url: Str) -> Bytes`
- `prefetchAll(urls: &Array[Str]) -> Bytes`
- `tint(node: UInt32, color: &Theme.Rgba) -> Bytes`
- `clearTint(node: UInt32) -> Bytes`

## Invariants and negative logic

- `prefetch` and `prefetchAll` emit `PREFETCH_IMAGE` (opcode 153) commits that decode off the main thread straight into each host's bounded memory cache (`pudu_image_cache` on iOS, `PuduImage.cache` on Android).
- `tint` packs `Theme.Rgba` into big-endian `0xRRGGBBAA` and emits `IMAGE_TINT` (opcode 154); `clearTint` emits `0u32` to restore untinted rendering.

## Grill Log

- **Q:** Why pack `Theme.Rgba` into one `UInt32` word on the wire? **A:** Matches the existing `Theme` color packing (`0xRRGGBBAA`), keeps the instruction to 3 words (12 bytes), and uses `0u32` as the clear sentinel. _Rejected:_ four separate channel words.

## Dependencies and consumers

Uses [[Std Mobile Stream]] and [[Std Mobile Theme]]. Consumed by mobile applications.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile View]]
