---
date: 2026-12-26
cover: One box for everything?
---

# Generics: write it once

It is moving day, and every box is the same box with something different inside. Write its type once, open it with one function, and see that Pudu still knows what each box holds.

## The program

In `Box[T]`, the `T` is a blank for a type. It is filled in when a box is made: text in the first one, a number in the second. A function can have blanks too, and the types in its signature say how what goes in and what comes out are related.

```pudu
module Moving

import Std.Io as Io

type Box[T] = { item: T }

fn open[T](box: Box[T]) -> T {
  box.item
}

fn firstOr[T](list: Array[T], spare: T) -> T {
  if list.isEmpty() { spare } else { list[0] }
}

fn swap[A, B](left: A, right: B) -> (B, A) {
  (right, left)
}

fn main() -> () {
  let shoes = Box{item: "red shoes"}
  let marbles = Box{item: 42}
  let tips: Array[Int] = []
  let _ = Io.writeLine("Inside: {open(shoes)}")
  let _ = Io.writeLine("One more: {open(marbles) + 1}")
  let _ = Io.writeLine("First to help: {firstOr(["Ana", "Leo"], "nobody")}")
  let _ = Io.writeLine("First tip: {firstOr(tips, 0)}")
  let _ = Io.writeLine("Swapped: {swap("lamp", 7)}")
}
```

```output
Inside: red shoes
One more: 43
First to help: Ana
First tip: 0
Swapped: (7, "lamp")
```

`open(marbles) + 1` works because that box holds a number. `open(shoes) + 1` is refused with `E3001` before the program runs: any type does not mean no type. `Array[T]` was generic all along, which is why one list type holds names in one place and numbers in another.

## Your challenge

Write `twice`: it takes one item of any type and gives back a list with two of them. Try it with text, then with a number, and write it only once.

## Keep reading

The chapter on [generics](/docs/generics) adds bounds, which ask a type for something, and the one on [collections](/docs/collections) shows the generic types you use every day.
