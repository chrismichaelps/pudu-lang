---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Sections.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, lists]
aliases: [Std Mobile Sections]
---
# Std Mobile Sections

## Purpose and interface

Sectioned virtualized lists, scroll-to-index coordinate mapping, sticky-header resolution, and
visible-range tracking built on top of `Std.Mobile.View.Recycled` and `Std.Mobile.Paging`.

Exports:
- `type Section[T] = { key: Str, title: Str, items: Array[T] }`
- `type Entry[T] = Header(Str, Str) | Item(Int, Int, T)`
- `type Layout[T] = { entries: Array[Entry[T]], sectionOffsets: Array[UInt32], headers: Array[(UInt32, Str, Str)] }`
- `flatten[T](sections: &Array[Section[T]]) -> Layout[T]`
- `total[T](layout: &Layout[T]) -> UInt32`
- `flatIndexOf[T](layout: &Layout[T], section: Int, item: Int) -> Option[UInt32]`
- `sectionHeaderIndex[T](layout: &Layout[T], section: Int) -> Option[UInt32]`
- `stickyHeaderAt[T](layout: &Layout[T], visible: UInt32) -> Option[(Str, Str)]`
- `visibleRange(visible: UInt32, pageSize: UInt32, totalCount: UInt32) -> (UInt32, UInt32)`
- `prefetchRange(visible: UInt32, pageSize: UInt32, lookahead: UInt32, totalCount: UInt32) -> (UInt32, UInt32)`: the half-open range of rows just past the visible range, of length `lookahead`.
- `isNearEnd(visible: UInt32, pageSize: UInt32, totalCount: UInt32, threshold: UInt32) -> Bool`: true when the viewport is within `threshold` rows of the end of the list.
- `window[T](layout: &Layout[T], tag: UInt32, visible: UInt32, pageSize: UInt32, columns: UInt32, renderHeader: fn(Str, Str) -> View.View, renderItem: fn(Int, Int, &T) -> View.View) -> View.View`

## Invariants and negative logic

- `flatten` emits one `Header(key, title)` followed by each `Item(sectionIndex, itemIndex, value)` in order, recording exact `UInt32` offsets for `Stream.scrollTo`.
- `flatIndexOf` returns `None` for out-of-range section or item indices rather than clamping silently.
- `stickyHeaderAt` returns the last header whose flat offset is `<= visible`, or `None` when the layout is empty.
- `window` produces collision-free keys (`"h:<key>"` for headers, `"i:<section>:<item>"` for items) and clamps `columns` to at least `1u32`.

## Grill Log

- **Q:** Why implement sectioned lists as a pure Pudu layout over `View.Recycled` instead of a new native collection-view opcode? **A:** Both iOS (`UICollectionView`) and Android (`RecyclerView`) already recycle keyed `View.Recycled` windows and support `Stream.scrollTo` and `Reached(tag, visible)`; flattening sections in Pudu guarantees identical indexing, sticky headers, and visibility tracking on both platforms with zero host duplication. _Rejected:_ duplicate native sectioned-list host views.

## Dependencies and consumers

Uses [[Std Mobile Paging]] and [[Std Mobile View]]. Consumed by mobile applications.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile View]]
