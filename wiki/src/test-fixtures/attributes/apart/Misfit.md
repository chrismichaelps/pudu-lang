---
type: module
path: "@root/test-fixtures/attributes/apart/Misfit.pudu"
fidelity: Active
aliases: [Apart Misfit Fixture]
tags: [module, test, attributes]
---
# Apart Misfit Fixture

Three `@default` literals that a derived trait's module does not accept. `Held` derives `Counted` with text, which fits what `Words` declares and not the `Field` declaration of `Counts`. `Beside` takes the same text through a derive written as a separate `derive impl`. `Shared` derives `Written` with the integer `7`, which `Words` refuses.

```pudu
module Misfit

import Counts {Counted}
import Words {Written}

/// Text fits what `Words` declares and not what the derived trait's module does.
type Held = { @default("many") size: Int } derives Counted

type Beside = { @default("many") size: Int }

derive impl Counted for Beside

/// Both traits read this one, and `Written` declares text.
type Shared = { @default(7) size: Int } derives Counted, Written

export fn main() -> Int { 0 }
```

Expected: three `E3105` diagnostics: at the text in `Held`, at the text in `Beside`, and at the integer in `Shared`.

## Grill Log

- **Q:** Why is text refused for `Held` when `Words` declares text? **A:** `Counted` reads the attribute as `Counts` declares it, so `Words` cannot make the value acceptable there.


## Referenced by

[[Type Check Attribute]] · [[Program Attribute Spec]] · [[src/test-fixtures/attributes/apart/Main]] · [[src/test-fixtures/attributes/apart/Counts]] · [[src/test-fixtures/attributes/apart/Words]]
