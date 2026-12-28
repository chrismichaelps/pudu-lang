---
date: 2026-12-26
cover: A function with a memory?
---

# Closures made simple

One coffee has many prices: a large one costs more, and a student pays less. Write each rule as a small function, hand it to another function, and meet the one that remembers.

## The program

A function literal such as `|price: Int| price + 1` is a value. It can have a name, go to another function, or come back from one. A closure is a function literal that uses a name from around it, and it keeps a copy of that value from the moment it was made.

```pudu
module Coffee

import Std.Io as Io

fn sell(name: Str, price: Int, change: fn(Int) -> Int) -> () {
  let _ = Io.writeLine("{name}: {change(price)} dollars")
}

fn discount(off: Int) -> fn(Int) -> Int {
  |price: Int| price - off
}

fn main() -> () {
  let large = |price: Int| price + 1
  let _ = Io.writeLine("Large menu: {[3, 4, 5].map(large)}")
  sell("Large coffee", 3, large)
  var tip = 2
  let withTip = |price: Int| price + tip
  tip = 100
  sell("Coffee with a tip", 3, withTip)
  sell("Coffee for a student", 5, discount(1))
  sell("Coffee for a friend", 5, discount(3))
}
```

```output
Large menu: [4, 5, 6]
Large coffee: 4 dollars
Coffee with a tip: 5 dollars
Coffee for a student: 4 dollars
Coffee for a friend: 2 dollars
```

The tip became 100 after `withTip` was made, and the coffee still costs 5. A closure that tries to change its copy, such as one that counts cups with `cups = cups + 1`, is refused with `E3076`.

## Your challenge

Write `greeter`: it takes a word, such as "Hello", and gives back a function that greets a name with it. Make one in English and one in your own language.

## Keep reading

The chapter on [functions](/docs/functions) shows more ways to pass them around, and the one on [ownership](/docs/ownership) explains what a closure copies.
