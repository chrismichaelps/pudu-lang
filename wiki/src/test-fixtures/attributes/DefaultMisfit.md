---
type: module
path: "@root/test-fixtures/attributes/DefaultMisfit.pudu"
fidelity: Active
aliases: [Default Misfit Fixture]
tags: [module, test, attributes]
---
# Default Misfit Fixture

Five `@default` literals that their fields cannot hold. Each is refused with `E3105` at the literal, before any decode runs.

```pudu
module DefaultMisfit

import Std.Json as Json

/// Each default is a value its field cannot hold.
type Settings = {
  @default("many") retries: Int,
  @default(1) name: Str,
  @default(300) level: UInt8,
  @default(null) active: Bool,
  @default(2) steps: Array[Int]
}

export fn main() -> Int { 0 }
```

Expected: five `E3105` diagnostics, one at each literal, reading `@default cannot give a field of type ... this value`. The five are, in order: the text `"many"` for `Int`, the integer `1` for `Str`, the integer `300` for `UInt8`, `null` for `Bool`, and the integer `2` for `Array[Int]`.

## Grill Log

- **Q:** Why refuse a text such as `"many"` for an integer field rather than leave it to decode? **A:** The text is not a number, so no decode can give the field a value. Refusing it at the literal keeps the failure at the point of the mistake.
- **Q:** Why is `300` refused for `UInt8` and not wrapped? **A:** A default outside the type's range has no value of that type, and a silent wrap would change the field.

## Referenced by

[[Type Field Literal]] · [[Program Attribute Spec]] · [[Std Json]]
