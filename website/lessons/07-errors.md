---
date: 2026-12-24
cover: One zero crashed my app
---

# Errors are values

A bill app worked for weeks, until zero friends came to dinner and it crashed. Write functions that say when they can fail, with `Result`, `Option`, and the question mark.

## The program

A function that can fail says so in its signature, so nobody can use its answer without deciding what happens when there is none. The question mark hands a failure to the caller and carries on with the value otherwise.

```pudu
module Bill

import Std.Io as Io

fn split(cents: Int, friends: Int) -> Result[Int, Str] {
  if friends == 0 { Err("nobody came to dinner") } else { Ok(cents / friends) }
}

fn withTip(cents: Int, friends: Int) -> Result[Int, Str] {
  let share = split(cents, friends)?
  Ok(share + share / 10)
}

fn main() -> () {
  for friends in [4, 0] {
    let answer = match withTip(8000, friends) {
      case Ok(share) => "Each pays " + show(share) + " cents"
      case Err(reason) => "No bill: " + reason
    }
    let _ = Io.writeLine(answer)
  }
}
```

```output
Each pays 2200 cents
No bill: nobody came to dinner
```

## Your challenge

Write `discount(price, percent)`. More than 100 percent is an `Err` with a good reason. What do you get for 80 with 25 percent, and for 80 with 120?

## Keep reading

The chapter on [errors](/docs/errors) has more on `Result`, `Option`, and the question mark.
