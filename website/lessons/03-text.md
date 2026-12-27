---
date: 2026-12-20
cover: How long is an emoji?
---

# Text, and how long an emoji is

One emoji can be three characters. Open one up to see why, clean up a messy name the way a real form needs, and turn text into a number safely.

## The program

Text never changes in Pudu. Every step gives you a new piece of text, so one step can follow another and what the person typed is still there at the end.

```pudu
module Text

import Std.Io as Io
import Std.Text

fn main() -> () {
  let typed = "  ana   LOPEZ "
  let name = Text.words(typed.toLower()).map(Text.capitalize).join(" ")
  let _ = Io.writeLine("Welcome, " + name)
  let next = match "29".toInt() {
    case Some(age) => "Next year you turn " + show(age + 1)
    case None => "That is not a number"
  }
  let _ = Io.writeLine(next)
}
```

```output
Welcome, Ana Lopez
Next year you turn 30
```

Reading a number out of text can fail, so `toInt` gives back an `Option` and the program decides what to say when there is no number.

## Your challenge

How long is the emoji of your country's flag, and what is inside it?

## Keep reading

The chapter on [text](/docs/text) has the rest of what you can do with it.
