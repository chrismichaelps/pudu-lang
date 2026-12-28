---
type: module
path: "@root/test-fixtures/attributes/RepeatedVariantName.pudu"
fidelity: Active
aliases: [Repeated Variant Name Fixture]
tags: [module, test, attributes]
---
# Repeated Variant Name Fixture

Two variants of one sum share the name `s`. Each derive refuses the type, so the sum gets one `E3093` for `Json.Encode` and one for `Json.Decode`.

```pudu
module RepeatedVariantName

import Std.Json as Json

/// `Square` would be read back as `Circle`.
type Shape = @json("s") Circle(Int) | @json("s") Square(Int) derives Json.Encode, Json.Decode

export fn main() -> Int { 0 }
```

Expected: two `E3093` diagnostics, one per derive, both at `Square`, the later variant.

## Grill Log

- **Q:** Why two diagnostics for one clash? **A:** Each derive reads the names on its own, and each refuses the type it is written for. A derive that is not written is not checked.

## Referenced by

[[Derive Member Names]] · [[Program Attribute Spec]] · [[Std Json]]
