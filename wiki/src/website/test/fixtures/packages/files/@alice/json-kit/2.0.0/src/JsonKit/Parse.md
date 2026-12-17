---
type: module
path: "@root/website/test/fixtures/packages/files/@alice/json-kit/2.0.0/src/JsonKit/Parse.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
grammar: "[[grammar/pudu]]"
tags: [website, fixture, packages]
aliases: [JSON Kit Parse]
---

# JSON Kit Parse

## Purpose and interface

A module of the `json-kit` 2.0.0 package fixture, declared as `JsonKit.Parse`. It exports `one`, which
returns `1` from a block body:

```text
export fn one() -> Int { 1 }
```

It is a stand-in parser entry, giving the package a second module beside `JsonKit.Value`.

## Grill Log

- **Q:** Why does the fixture return a fixed value instead of parsing text? **A:** The package fixture tests
  how modules are discovered and loaded. A constant keeps the test about the loader, not about parsing.

## Referenced by

website/_MOC · [[JSON Kit Value]]
