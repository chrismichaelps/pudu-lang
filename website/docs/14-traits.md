# Traits and methods

A trait names behavior that types can provide. An implementation provides it for one type, and generic code can ask for any type that does.

## Declaring and implementing a trait

```pudu
module Animals

/// Something that makes a sound.
trait Speak {
  fn sound(self: &Self) -> Str
}

type Dog = { name: Str }

type Cat = { name: Str }

impl Speak for Dog {
  fn sound(self: &Self) -> Str { "{self.name} says woof" }
}

impl Speak for Cat {
  fn sound(self: &Self) -> Str { "{self.name} says meow" }
}

fn main() {
  print(Dog{name: "Rex"}.sound())
  print(Cat{name: "Tom"}.sound())
}
```

```output
Rex says woof
Tom says meow
```

An implementation provides every method the trait leaves without a body, with the signature the trait declares, and nothing else. A method that is missing, misspelled, repeated or written with another signature is refused before the program runs.

Inside an implementation, `Self` is the type being implemented. An implementation must live in the module that declares the trait or the module that declares the type, so two libraries can never provide conflicting implementations of the same pair.

## Where methods come from

A value has methods from exactly two places:

- the built-in methods of `Array`, `Str`, `Map`, `Set`, and `Char`, such as `text.trim()` and `items.length()`, plus `toText()`, which every value has;
- the `impl` blocks a program writes.

An `impl` that declares `toText` replaces the built-in one for that type.

Everything else is a module function called with the value as an argument. `Option` is an ordinary sum type that nothing implements methods for, so its helpers read `Option.unwrapOr(value, fallback)`, not `value.unwrapOr(fallback)`.

## Qualified calls

A method can also be called through the type or the trait, with the receiver as the first argument. This is how a program chooses between two traits that both declare a method of the same name for one type:

```pudu
module Qualified

/// Something with a printable label.
trait Labelled {
  fn label(self: &Self) -> Str
}

type Robot = { id: Int }

impl Labelled for Robot {
  fn label(self: &Self) -> Str { "robot {self.id}" }
}

fn main() {
  let robot = Robot{id: 7}
  print("robot.label()           = {robot.label()}")
  print("Labelled.label(&robot)  = {Labelled.label(&robot)}")
}
```

```output
robot.label()           = robot 7
Labelled.label(&robot)  = robot 7
```

## Generic bounds

A type parameter can require traits, so a generic function can use what those traits promise:

```pudu
module Bounds

/// Something that can describe itself in a phrase.
trait Describe {
  fn describe(self: &Self) -> Str
}

type Planet = { name: Str, moons: Int }

impl Describe for Planet {
  fn describe(self: &Self) -> Str { "{self.name}, with {self.moons} moons" }
}

/// An announcement for anything that can describe itself.
fn announce[T: Describe](thing: &T) -> Str {
  "Here is {thing.describe()}."
}

fn main() {
  print(announce(&Planet{name: "Mars", moons: 2}))
}
```

```output
Here is Mars, with 2 moons.
```

## Mixing types behind a trait

`dynamic Trait` is the type of some value that implements the trait, without naming which type it is. It is what a collection of different implementations needs:

```pudu
module Chorus

/// Something that makes a sound.
trait Speak {
  fn sound(self: &Self) -> Str
}

type Dog = { name: Str }

type Cat = { name: Str }

impl Speak for Dog {
  fn sound(self: &Self) -> Str { "woof" }
}

impl Speak for Cat {
  fn sound(self: &Self) -> Str { "meow" }
}

fn main() {
  let pets: Array[dynamic Speak] = [Dog{name: "Rex"}, Cat{name: "Tom"}, Dog{name: "Ace"}]
  print(pets.map(|pet| pet.sound()).join(", "))
}
```

```output
woof, meow, woof
```

A concrete value becomes a `dynamic` one wherever that is what the context expects. Going the other way — from a `dynamic` value back to a concrete type — is never automatic.

## Implementations a type can derive

Many traits have one obvious implementation: compare every field, hash every field, show every field. A type asks for those with `derives Eq, Hash, Show` rather than writing them, and a library can write its own derive once for every type. See [Derives](/docs/derives).
