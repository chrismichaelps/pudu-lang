---
type: module
path: "@root/test-fixtures/attributes/RepeatedFieldName.pudu"
fidelity: Active
aliases: [Repeated Field Name Fixture]
tags: [module, test, attributes]
---
# Repeated Field Name Fixture

Two fields of one record would be written under the same JSON key. The later field is refused with `E3093`, at the field that repeats the name.

```pudu
module RepeatedFieldName

import Std.Json as Json

/// Both fields would be written under "k".
type Pair = { @json("k") left: Int, k: Int } derives Json.Encode

export fn main() -> Int { 0 }
```

Expected: one `E3093` diagnostic at `k`, the later field.

## Grill Log

- **Q:** Why is the second field the one refused? **A:** The first field's name is correct; the second is the duplicate that has to be renamed, so the refusal sits where the change is made.

## Referenced by

[[Derive Member Names]] · [[Program Attribute Spec]] · [[Std Json]]
