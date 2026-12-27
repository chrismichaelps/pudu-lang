---
date: 2026-12-19
cover: 0.1 + 0.2
---

# Numbers, and why 0.1 + 0.2 is not 0.3

Ask a computer for 0.1 + 0.2 and it answers 0.30000000000000004. See why that happens, fix it with one letter, and split a real bill without losing a cent.

## The program

A `Float` is fast and close enough for measuring. A `Decimal` keeps every digit you wrote, which is what money needs, and it is written with a `d` after the number.

```pudu
module Numbers

import Std.Io as Io

fn main() -> () {
  let _ = Io.writeLine(show(0.1 + 0.2))
  let _ = Io.writeLine(show(0.1d + 0.2d))
  let cents = 10000
  let friends = 3
  let _ = Io.writeLine("Each pays " + show(cents / friends) + " cents")
  let _ = Io.writeLine("Left over: " + show(cents % friends))
}
```

```output
0.30000000000000004
0.3
Each pays 3333 cents
Left over: 1
```

The remainder is the cent that goes missing when three friends split one hundred dollars. The lesson decides who pays it.

## Your challenge

Take the same bill and four friends. How much does the last one pay so that nobody loses a cent?

## Keep reading

The chapter on [numbers](/docs/numbers) covers every kind of number and how to choose one.
