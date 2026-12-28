---
type: module
path: "@root/test-fixtures/attributes/apart/Counts.pudu"
fidelity: Active
aliases: [Apart Counts Fixture]
tags: [module, test, attributes]
---
# Apart Counts Fixture

Declares `default(Field)` and the `Counted` derive, which counts the fields that carry a `default`. Exports nothing that `Main` can misread: its declaration is its own.

```pudu
module Counts

import Std.Meta as Meta

/// A value of the field's own type.
export attribute default(Field)

export trait Counted {
  fn counted(self: &Self) -> Int
}

export derive Counted for T: Record {
  fn counted(self: &T) -> Int {
    var total = 0
    comptime for field: Meta.Field[T, F] in Meta.fields[T]() {
      if let Some(_) = field.literal("default") { total = total + 1 }
    }
    total
  }
}
```

Expected: no diagnostic on its own; it supplies the `Counted` trait and the `Field` declaration used by [[src/test-fixtures/attributes/apart/Main]].

## Grill Log

- **Q:** Why is the `Field` declaration kept apart from `Words`? **A:** Two modules declare `default` with different arguments, so the test needs both to exist and be read by their own trait.


## Referenced by

[[src/test-fixtures/attributes/apart/Main]] · [[src/test-fixtures/attributes/apart/Misfit]]
