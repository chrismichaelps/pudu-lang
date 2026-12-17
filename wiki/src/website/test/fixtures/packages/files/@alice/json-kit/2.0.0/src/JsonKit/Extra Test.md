---
type: module
path: "@root/website/test/fixtures/packages/files/@alice/json-kit/2.0.0/src/JsonKit/Extra Test.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
grammar: "[[grammar/pudu]]"
tags: [website, fixture, packages]
aliases: [JSON Kit Extra Test]
---

# JSON Kit Extra Test

## Purpose and interface

A module of the `json-kit` 2.0.0 package fixture, declared as `JsonKit.Extra`, exporting one function:

```text
export fn answer() -> Int = 42
```

The file name contains a space, so the fixture exercises package file handling for a name with a space.

## Grill Log

- **Q:** Why is the function a constant expression rather than a block? **A:** The fixture needs one exported
  function with the shortest body, so a test can check the value without depending on any other module.

## Referenced by

website/_MOC
