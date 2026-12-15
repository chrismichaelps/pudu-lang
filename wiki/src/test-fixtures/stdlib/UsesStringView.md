---
type: module
path: "@root/test-fixtures/stdlib/UsesStringView.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses String View]
---

# Uses String View

## Purpose and interface

"é" is two bytes, "中" three and "😀" four.

Imports:

- `import Std.Iter {Sequence}`
- `import Std.StringView as StringView`
- `import Std.StringView {View}`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** "é" is two bytes, "中" three and "😀" four.

## Referenced by

[[Std Iter]] · [[Std StringView]]
