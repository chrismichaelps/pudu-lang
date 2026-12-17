---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Route.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, navigation, links]
aliases: [Std Mobile Route]
---
# Std Mobile Route

## Purpose and interface

Typed deep-link and universal-link URL parser and pattern router for `View.Linked(url)` events on
iOS and Android.

Exports:
- `type Parsed = { scheme: Str, host: Str, path: Str, query: Map[Str, Str] }`
- `type Route = { name: Str, pattern: Str }`
- `type Matched = { name: Str, params: Map[Str, Str], query: Map[Str, Str] }`
- `parseUrl(url: Str) -> Option[Parsed]`
- `matchPattern(pattern: Str, path: Str) -> Option[Map[Str, Str]]`
- `resolve(routes: &Array[Route], url: Str) -> Option[Matched]`

## Invariants and negative logic

- `parseUrl` requires a non-empty scheme followed by `://`, strips fragments (`#...`), normalizes custom-scheme `app://items/42` paths as `"/items/42"` (combining host + path when appropriate for route matching), and parses `key=value` query pairs.
- `matchPattern` matches literal segments, `:name` parameters (requiring non-empty segment), and trailing `*name` catch-all segments; mismatched segment counts return `None`.
- `resolve` returns the first matching route in declaration order, or `None` when none match.

## Grill Log

- **Q:** How should custom schemes like `notes://item/42` match `/item/:id`? **A:** On custom schemes (`scheme != "http" && scheme != "https"`), the authority segment is commonly the first route segment, so `resolve` tries `parsed.path` first and falls back to `"/" + parsed.host + parsed.path` when `parsed.host` is non-empty. _Rejected:_ requiring `notes:///item/42` triple slashes.

## Dependencies and consumers

Depends on no other `Std.Mobile` module. Consumed by mobile applications handling `View.Linked`.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile View]]
