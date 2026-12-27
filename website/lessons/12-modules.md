---
date: 2026-12-27
cover: Your code needs more rooms 🍕
---

# Modules: a room for everything

A pizza place with the oven, the tables and the secret sauce in one room works for a while. Give the kitchen its own file, open a window with `export`, and keep the recipe where nobody outside can reach it.

## The kitchen

One file is one module, and they share a name: `Kitchen.pudu` begins with `module Kitchen`. What a file declares stays private until it says `export`, so `pizza` can be ordered from outside and `sauce` cannot.

```pudu
module Kitchen

fn sauce() -> Str { "grandma's sauce" }

export fn pizza(topping: Str) -> Str {
  "{topping} pizza with {sauce()}"
}
```

## The drinks

A file may live in a folder, and the name follows the path. This one is `Menu/Drinks.pudu`.

```pudu
module Menu.Drinks

export fn lemonade() -> Str { "cold lemonade" }
```

## The order

`Main.pudu` brings both in. Curly braces pick one name, which is then used on its own, and `as` gives a module a shorter name.

```pudu
module Main

import Std.Io as Io
import Kitchen {pizza}
import Menu.Drinks as Drinks

fn main() -> Int {
  let _ = Io.writeLine("Here you go: {pizza("mushroom")}")
  let _ = Io.writeLine("And to drink: {Drinks.lemonade()}")
  0
}
```

```output
Here you go: mushroom pizza with grandma's sauce
And to drink: cold lemonade
```

Asking for `Kitchen.sauce()` is refused with `E3033` before the program runs. That is what lets you change the recipe tomorrow: nobody outside the kitchen was using it. `import Std.Io` works the same way, and it has been in your programs since the first lesson.

## Your challenge

Make a `Kitchen` file with one dish and one secret, and a `Main` file that takes the order. The playground holds one file, so [install Pudu](/download) and run `pudu run Main.pudu` on your computer.

## Keep reading

The chapter on [modules](/docs/modules) covers constants, packages and the manifest of a project, and the one on [dependencies](/docs/dependencies) brings in code that other people wrote.
