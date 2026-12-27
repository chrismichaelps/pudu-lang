---
date: 2026-12-21
cover: Why didn't my list change?
---

# Lists, and why yours did not change

You add a friend to the list, you print it, and the friend is not there. Plan a party to find out why, and learn lists, ranges, and sets on the way.

## The program

Adding to a list gives you a new list and leaves the old one as it was. Keep the new one by assigning it to a `var`.

```pudu
module Party

import Std.Io as Io

fn main() -> () {
  var guests = ["Ana", "Leo"]
  let _ = guests.push("Mia")
  let _ = Io.writeLine(show(guests.length()))
  guests = guests.push("Mia")
  let _ = Io.writeLine(guests.join(", "))
  let coming = setOf(["Ana", "Mia"])
  for guest in guests {
    if !coming.contains(guest) {
      let _ = Io.writeLine(guest + " has not answered")
    }
  }
}
```

```output
2
Ana, Leo, Mia
Leo has not answered
```

## Your challenge

Add up all the numbers from 1 to 100 with a range.

## Keep reading

The chapter on [collections](/docs/collections) covers lists, maps, and sets in full.
