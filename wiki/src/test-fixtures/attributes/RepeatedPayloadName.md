---
type: module
path: "@root/test-fixtures/attributes/RepeatedPayloadName.pudu"
fidelity: Active
aliases: [Repeated Payload Name Fixture]
tags: [module, test, attributes]
---
# Repeated Payload Name Fixture

Two named payload fields of one variant are both written under `side` by `@binary`. The binary derive refuses the type at the later field.

```pudu
module RepeatedPayloadName

import Std.Binary as Binary

type Shape = Dot | Rect{@binary("side") w: Int, @binary("side") h: Int} derives Binary.Encode

export fn main() -> Int { 0 }
```

Expected: one `E3093` diagnostic at `h`, the later payload field.

## Grill Log

- **Q:** Why check named payload fields as well as record fields? **A:** A named payload is written as an object of its fields, so a repeated name corrupts it in the same way a repeated record field would.

## Referenced by

[[Derive Member Names]] · [[Program Attribute Spec]] · [[Std Binary]]
