---
type: module
path: "@root/test-fixtures/attributes/MisreadKind.pudu"
fidelity: Active
aliases: [Misread Kind Fixture]
tags: [module, test, attributes]
---
# Misread Kind Fixture

A derive definition reads attributes in ways their declarations do not allow. No type uses the derive, and each read is refused all the same, because `attributeOr` is checked where the derive is written.

```pudu
module MisreadKind

import Std.Meta as Meta

attribute low(Int)
attribute tag(Str)
attribute flag
attribute span(Int, Int)

trait Describe {
  fn describe(self: &Self) -> Str
}

/// No type asks for this derive, and each read is refused all the same.
derive Describe for T: Record {
  fn describe(self: &T) -> Str {
    var text = ""
    comptime for field: Meta.Field[T, F] in Meta.fields[T]() {
      if field.attributeOr("low", false) { text = text + "a" }
      text = text + show(field.attributeOr("tag", 0))
      text = text + field.attributeOr("flag", "none")
      text = text + show(field.attributeOr("span", 0))
      text = text + show(field.attributeOr("low", 0)) + field.attributeOr("low", "none")
    }
    text
  }
}

export fn main() -> Int { 0 }
```

Expected: four `E3105` diagnostics, one at each refused read:

| Read | Refusal |
|---|---|
| `attributeOr("low", false)` | `low` is declared `Int`, and the fallback is a `Bool` |
| `attributeOr("tag", 0)` | `tag` is declared `Str`, and the fallback is an integer |
| `attributeOr("flag", "none")` | `flag` takes no argument, and a read takes one |
| `attributeOr("span", 0)` | `span` takes two arguments, and a read takes one |

The read `attributeOr("low", "none")` is accepted: a `Str` fallback reads the written form of an attribute of any kind.

## Grill Log

- **Q:** Why accept a `Str` fallback on an integer attribute? **A:** A text fallback asks for the written form, which every literal has, so the read cannot disagree with the attribute.

## Referenced by

[[Type Check Attribute]] · [[Program Attribute Spec]] · [[Derive Member Names]]
