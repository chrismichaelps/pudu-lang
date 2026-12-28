---
type: module
path: "@root/test-fixtures/attributes/apart/Own.pudu"
fidelity: Active
aliases: [Apart Own Fixture]
tags: [module, test, attributes]
---
# Apart Own Fixture

Declares its own `default(Int)` and imports `Words`, which declares `default(Str)`. The type `Bad` writes text, which the module's own declaration refuses even though `Words` would accept it.

```pudu
module Own

import Words {Written}

/// This module's own attribute, whatever `Words` declares.
attribute default(Int)

type Good = { @default(1) size: Int }
type Bad = { @default("x") size: Int }

export fn main() -> Int { 0 }
```

Expected: one `E3105` diagnostic, at the text in `Bad`. `Good` is accepted.

## Grill Log

- **Q:** Why does the module's own declaration win over the imported one? **A:** A module reads its own attribute as it declares it, so an imported declaration of the same name does not change its uses.


## Referenced by

[[Type Check Attribute]] · [[Program Attribute Spec]] · [[src/test-fixtures/attributes/apart/Main]]
