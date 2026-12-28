---
type: module
path: "@root/test-fixtures/attributes/apart/Main.pudu"
fidelity: Active
aliases: [Apart Main Fixture]
tags: [module, test, attributes]
---
# Apart Main Fixture

Each type's `@default` is read as the trait it derives declares it. `Plan` derives `Written` (text), `Held` derives `Counted` (a field of its own type), and `Shared` derives both, so its value must satisfy both modules.

```pudu
module Main

import Counts {Counted}
import Words {Written}

/// Each type's attribute is read as the trait it derives declares it.
type Plan = { @default("2") workers: Int } derives Written
type Held = { @default(7) size: Int, name: Str } derives Counted
type Shared = { @default("x") name: Str } derives Counted, Written

export fn main() -> Str {
  Plan{workers: 1}.written() + show(Held{size: 1, name: ""}.counted())
    + show(Shared{name: ""}.counted()) + Shared{name: ""}.written()
}
```

Expected: no diagnostic; `main` answers `"2,11x,"`. `Plan` writes `2,`, `Held` and `Shared` each count one default, and `Shared` writes `x,`.

## Grill Log

- **Q:** Why does one type derive two traits that declare `default` differently? **A:** It shows both readings can hold at once: `"x"` fits the text declared by `Words` and the field declared by `Counts`.


## Referenced by

[[Type Check Attribute]] · [[Program Attribute Spec]] · [[src/test-fixtures/attributes/apart/Misfit]] · [[src/test-fixtures/attributes/apart/Own]]
