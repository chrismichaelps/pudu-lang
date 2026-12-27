---
date: 2026-12-23
cover: Delivered and cancelled?
---

# Build your own types

A pizza app says an order is delivered and cancelled at the same time. Build your own records and choices, and make that bug impossible to write.

## The program

A record keeps values that belong together. A choice is one of several cases and never two, and each case can carry what only it needs.

```pudu
module Pizza

import Std.Io as Io

type Status = Baking | OnTheWay(Str) | Delivered | Cancelled(Str)

type Order = { pizza: Str, status: Status }

fn describe(order: &Order) -> Str {
  order.pizza + match order.status {
    case Baking => " is in the oven"
    case OnTheWay(driver) => " is on its way with " + driver
    case Delivered => " was delivered"
    case Cancelled(reason) => " was cancelled: " + reason
  }
}

fn main() -> () {
  let order = Order{pizza: "Margherita", status: Baking}
  let _ = Io.writeLine(describe(&order))
  let sent = Order{..order, status: OnTheWay("Leo")}
  let _ = Io.writeLine(describe(&sent))
}
```

```output
Margherita is in the oven
Margherita is on its way with Leo
```

## Your challenge

Make a `Shape` that is a `Circle` or a `Rectangle`, and a function for its area. Which is bigger, `Circle(3.0)` or `Rectangle(4.0, 5.0)`?

## Keep reading

The chapter on [types](/docs/types) covers records and choices in detail.
