---
date: 2026-12-22
cover: Why is this baby paying $5?
---

# Decisions and loops

Babies get in for free, and the ticket machine just charged one five dollars. Find out why, and teach a program to decide with `if`, `match`, `for`, and `while`.

## The program

An `if` gives back a value, and its questions are asked from the top. The first one that is true wins, so the narrowest question has to come first.

```pudu
module Tickets

import Std.Io as Io

fn price(age: Int) -> Int {
  if age < 3 { 0 } else if age < 12 { 5 } else { 10 }
}

fn main() -> () {
  for age in [1, 8, 30] {
    let _ = Io.writeLine("Age " + show(age) + " pays $" + show(price(age)))
  }
}
```

```output
Age 1 pays $0
Age 8 pays $5
Age 30 pays $10
```

Ask `age < 12` before `age < 3` and the baby pays again. Nothing crashes, which is what makes the mistake easy to miss.

## Your challenge

Write FizzBuzz from 1 to 100. How many times does it say FizzBuzz?

## Keep reading

The chapter on [control flow](/docs/control-flow) goes through every form shown here.
