---
date: 2026-12-27
cover: Can your type say hello? 👋
---

# Traits: make a type keep a promise

There is a party, and everyone at the door has to say hello. Write that promise once as a trait, let a dog, a robot and a cat each keep it in their own way, and see Pudu stop a guest that never made it.

## The program

`trait Greet` says what a guest can do, and each `impl` says how one type does it. The bound in `welcome[T: Greet]` is the door: any type may come in, as long as it made the promise. The trait also writes `hello` itself, using `name`, so a type that is happy with that greeting only has to give its name.

```pudu
module Party

import Std.Io as Io

type Dog = { name: Str }

type Robot = { number: Int }

type Cat = { name: Str }

trait Greet {
  fn name(self: &Self) -> Str

  fn hello(self: &Self) -> Str { "Hi! I'm {self.name()}." }
}

impl Greet for Dog {
  fn name(self: &Self) -> Str { self.name }

  fn hello(self: &Self) -> Str { "Woof! I'm {self.name}!" }
}

impl Greet for Robot {
  fn name(self: &Self) -> Str { "number {self.number}" }

  fn hello(self: &Self) -> Str { "Beep. I am {self.name()}." }
}

impl Greet for Cat {
  fn name(self: &Self) -> Str { self.name }
}

fn welcome[T: Greet](guest: T) -> () {
  let _ = Io.writeLine("Come in! {guest.hello()}")
}

fn main() -> () {
  welcome(Dog{name: "Coco"})
  welcome(Robot{number: 7})
  welcome(Cat{name: "Luna"})
}
```

```output
Come in! Woof! I'm Coco!
Come in! Beep. I am number 7.
Come in! Hi! I'm Luna.
```

The cat wrote one line and got its greeting for free. `welcome(42)` is refused with `E3012` before the program runs, because `Int` never made the promise.

## Your challenge

Write a trait called `Sing` and give it to three animals, each with its own song. Then write one function, `concert`, that lets any of them on stage.

## Keep reading

The chapter on [traits](/docs/traits) covers bounds and defaults in full, and the one on [generics](/docs/generics) shows where the `T` comes from.
