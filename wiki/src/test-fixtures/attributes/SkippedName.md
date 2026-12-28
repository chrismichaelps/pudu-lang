---
type: module
path: "@root/test-fixtures/attributes/SkippedName.pudu"
fidelity: Active
aliases: [Skipped Name Fixture]
tags: [module, test, attributes]
---
# Skipped Name Fixture

A `@skip` field is never written, so its `@json` name does not take part in the uniqueness check. Here the skipped field is written under `k` and the other field is also `k`, and the type is accepted.

```pudu
module SkippedName

import Std.Json as Json
import Std.Meta

/// A skipped field is never written, so it holds no name.
type Pair = { @skip @json("k") left: Option[Int], k: Int } derives Json.Encode, Json.Decode

export fn main() -> Int { 0 }
```

Expected: no diagnostics.

## Grill Log

- **Q:** Why accept a clash with a skipped field? **A:** Nothing is written under the skipped name, so the encoded output cannot be ambiguous. Refusing it would reject a correct type.

## Referenced by

[[Derive Member Names]] · [[Program Attribute Spec]] · [[Std Json]]
