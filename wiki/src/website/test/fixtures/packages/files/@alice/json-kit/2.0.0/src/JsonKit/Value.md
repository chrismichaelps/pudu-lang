---
type: module
path: "@root/website/test/fixtures/packages/files/@alice/json-kit/2.0.0/src/JsonKit/Value.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
grammar: "[[grammar/pudu]]"
tags: [website, fixture, packages]
aliases: [JSON Kit Value]
---

# JSON Kit Value

## Purpose and interface

A module of the `json-kit` 2.0.0 package fixture, declared as `JsonKit.Value`. It defines a sum type and one
exported reader:

```text
export type Value = Text(Str) | Number(Int)
export fn textOf(value: Value) -> Str
```

`textOf` returns the held text for a `Text` value and the empty text for a `Number` value.

## Grill Log

- **Q:** Why does `textOf` return the empty text for a number instead of failing? **A:** The reader is total
  over the sum type, so a caller never meets an error for a value of the other variant. The file documents
  the empty text as the result.

## Referenced by

website/_MOC · [[JSON Kit Parse]]
