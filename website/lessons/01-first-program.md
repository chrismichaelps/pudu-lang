---
date: 2026-12-18
cover: Your first program
---

# Your first program

Write, run, break, and fix your first Pudu program in under four minutes. There is nothing to install, because everything happens in the browser.

## The program

The lesson begins with one line that says hello and ends with a type, a function, and a choice between cases. This is where it arrives.

```pudu
module Hello

import Std.Io as Io

type Time = Morning | Evening

fn greet(name: Str, time: Time) -> Str {
  match time {
    case Morning => "Good morning, " + name + "!"
    case Evening => "Good evening, " + name + "!"
  }
}

fn main() -> () {
  let _ = Io.writeLine(greet("Ana", Morning))
  let _ = Io.writeLine(greet("Leo", Evening))
}
```

```output
Good morning, Ana!
Good evening, Leo!
```

Take the `Evening` line out of the `match` and run it again. Pudu refuses to start the program and names the case you forgot, which is the habit the rest of the course builds on.

## Your challenge

Add an `Afternoon` to the program. Change the type first and let the compiler tell you what else has to change.

## Keep reading

Open the [playground](/playground) and type along, or read the [introduction](/docs/introduction) and [getting started](/docs/getting-started) when you want Pudu on your own machine.
