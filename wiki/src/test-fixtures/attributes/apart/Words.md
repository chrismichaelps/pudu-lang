---
type: module
path: "@root/test-fixtures/attributes/apart/Words.pudu"
fidelity: Active
aliases: [Apart Words Fixture]
tags: [module, test, attributes]
---
# Apart Words Fixture

Declares `default(Str)` and the `Written` derive, which joins each field's `default` text, or `none` when absent.

```pudu
module Words

import Std.Meta as Meta

/// Text that stands in for a missing field.
export attribute default(Str)

export trait Written {
  fn written(self: &Self) -> Str
}

export derive Written for T: Record {
  fn written(self: &T) -> Str {
    var text = ""
    comptime for field: Meta.Field[T, F] in Meta.fields[T]() {
      text = text + field.attributeOr("default", "none") + ","
    }
    text
  }
}
```

Expected: no diagnostic on its own; it supplies the `Written` trait and the text declaration of `default` used by [[src/test-fixtures/attributes/apart/Main]].

## Grill Log

- **Q:** Why does the derive fall back to `none`? **A:** A field without a `default` still gives one word per field, so the output has a fixed shape.


## Referenced by

[[src/test-fixtures/attributes/apart/Main]] · [[src/test-fixtures/attributes/apart/Misfit]]
