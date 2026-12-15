---
type: module
path: "@root/test-fixtures/stdlib/UsesNonEmptyMultiKeyAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Non Empty Multi Key All]
---

# Uses Non Empty Multi Key All

## Purpose and interface

Every export of `Std.NonEmpty` and `Std.MultiKeyMap`.

The first is a sequence that always holds something, so what is checked is that the promise is kept where it is easiest to break: a sequence of one, where the first element and the last are the same and everything after the first is nothing. A function reading the last element out of the tail answers wrongly there and correctly everywhere else.

The second is a map that can be asked about half a key, which is the whole reason to reach for it. Both halves are asked, and both are asked after a removal: an index left claiming a key whose entries are gone would answer a partial question with entries the map no longer holds.

Imports:

- `import Std.Map as Map`
- `import Std.MultiKeyMap as MultiKeyMap`
- `import Std.NonEmpty as NonEmpty`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Built, and read back as ordinary data.

## Referenced by

[[Std Map]] · [[Std MultiKeyMap]] · [[Std NonEmpty]] · [[Std Option]]
