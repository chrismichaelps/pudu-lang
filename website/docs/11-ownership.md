# Ownership and references

Pudu writes what may change where a reader can see it: `var` on a binding, `mut` on a record field, and `&mut` in a signature and at the call. A value that must be cleaned up also has one owner. This page covers which values move, how a function borrows a value to read it or to change it, and what the checker refuses.

## Values with one owner

Most values can be used as often as a program needs them. Assigning a number, a text, an array, or a record to another name, or passing it to a function, leaves the original usable.

A type that implements `Drop` is different, because its values have work to do when they are no longer needed. Each such value has one owner, and its `drop` runs once, when that owner is done with it. Assigning the value, or passing it to a function by value, moves it to a new owner. Borrowing it with `&` leaves it where it is:

```pudu
module Owners

/// A numbered seat, handed back when its owner is done with it.
type Seat = { number: Int }

impl Drop for Seat {
  fn drop(self: &mut Self) -> () {
    print("seat {self.number} released")
    ()
  }
}

/// Reads a seat it does not own.
fn describe(seat: &Seat) { print("seat {seat.number} is taken") }

/// Takes ownership of a seat, which is released when the call ends.
fn leave(seat: Seat) { print("leaving seat {seat.number}") }

fn main() {
  let seat = Seat{number: 7}
  describe(&seat)
  leave(seat)
  print("end of main")
}
```

```output
seat 7 is taken
leaving seat 7
seat 7 released
end of main
```

`leave(seat)` moves the seat, so it is released when `leave` ends. Using `seat` after that call, even as `describe(&seat)`, is refused with `E4001`.

A record, an `Option`, or a `Result` that holds such a value has one owner as well. An array cannot hold one, and is refused with `E4004`.

## let and var

A `let` binding never changes. A `var` binding may be assigned again:

```pudu
module Bindings

/// How many terms of the series below are summed.
const TERMS: Int = 5

fn main() {
  let terms = TERMS
  var total = 0
  var k = 0
  while k < terms {
    total = total + k * k
    k = k + 1
  }
  print("0² + 1² + 2² + 3² + 4² = {total}")
}
```

```output
0² + 1² + 2² + 3² + 4² = 30
```

Assigning to a `let`, a parameter, or a name bound by a pattern is refused with `E3078`. To work with a changing copy of a parameter, bind it again: `var remaining = count`.

## Borrowing with & and &mut

| Type | Meaning |
| --- | --- |
| `&T` | a shared borrow: read the value, do not change it |
| `&mut T` | an exclusive borrow: the one place allowed to change the value |

A borrow is written at the call as well as in the signature, and `*` reads or writes through a reference:

```pudu
module Borrowing

/// Reads a mark through a shared reference.
fn read(mark: &Int) -> Int { *mark }

/// Adds bonus points to a mark through an exclusive reference.
fn award(mark: &mut Int, points: Int) {
  *mark = *mark + points
}

fn main() {
  var mark = 40
  award(&mut mark, 2)
  print("read(&mark) = {read(&mark)}")
}
```

```output
read(&mark) = 42
```

`award(&mut mark, 2)` lends the variable `mark` to the call. Whatever `award` stores through its parameter is in `mark` when the call returns — whether the function finished normally, left early with `return`, or left through `?`.

There is no implicit conversion between a value and a reference in either direction: a value where a reference is wanted must be borrowed, and a reference where a value is wanted must be dereferenced. A field reached through a reference needs no `*`, so `user.name` works whether `user` is a `User` or a `&User`.

## Records with mut fields

A record field changes only when its type declares it `mut`, and only through a binding that may change: a `var`, or a `&mut` borrow. A method that changes its receiver takes `self: &mut Self`, and is called on a receiver that could itself be assigned:

```pudu
module Counters

/// A labelled tally whose count may change in place.
type Counter = { mut count: Int, label: Str }

/// Something that advances by one step.
trait Tick {
  fn tick(self: &mut Self) -> ()
}

impl Tick for Counter {
  fn tick(self: &mut Self) -> () {
    self.count = self.count + 1
  }
}

fn main() {
  var clicks = Counter{count: 0, label: "clicks"}
  clicks.tick()
  clicks.tick()
  clicks.count = clicks.count + 1
  print("{clicks.label}: {clicks.count}")
}
```

```output
clicks: 3
```

`label` is not declared `mut`, so `clicks.label = "taps"` is refused with `E3079`. A whole new value can always be built instead, with `Counter{..clicks, label: "taps"}`.

## Elements of arrays

An element of an array is a place too:

```pudu
module Scaling

/// Multiplies every element of an array by a factor, in place.
fn scale(values: &mut Array[Int], factor: Int) {
  for i in 0..values.length() {
    values[i] = values[i] * factor
  }
}

fn main() {
  var prices = [10, 20, 30]
  scale(&mut prices, 2)
  prices[0] = 1
  print("prices = {prices}")
}
```

```output
prices = [1, 40, 60]
```

The methods on a collection still answer new values: `prices.push(40)` gives a longer array and leaves `prices` as it was, so writing it as a statement on its own does nothing and is reported as a warning. Text, tuples, and maps have no element places; `counts = counts.insert(key, value)` is how a map changes.

## Two borrows of one place

A call may be lent several places, but not the same one twice, and not a place together with something that contains it:

```pudu
module Swaps

/// Two whole numbers, each of which may change in place.
type Pair = { mut left: Int, mut right: Int }

/// Exchanges the values two places hold.
fn exchange(first: &mut Int, second: &mut Int) {
  let held = *first
  *first = *second
  *second = held
}

fn main() {
  var pair = Pair{left: 1, right: 2}
  exchange(&mut pair.left, &mut pair.right)
  print("pair = {pair}")
}
```

```output
pair = Pair{left: 2, right: 1}
```

`exchange(&mut pair.left, &mut pair.left)` is refused with `E3082`, and so is lending `&mut pair` beside `&mut pair.left`.

## Where &mut may appear

An exclusive borrow lasts exactly as long as the call it was lent to. So `&mut T` is only ever the type of a parameter, and `&mut place` is only ever written as an argument. It is refused as a function's result, in a binding, in a record field or variant, inside another type such as `Option[&mut Int]`, as a parameter of an `async fn`, and in a closure that captures one. A function that holds a `&mut` parameter may lend it on by name: `award(mark, 1)`.

| Code | Refused |
| --- | --- |
| `E3076` | a change to a name a closure captured |
| `E3077` | an assignment to something that is not a place |
| `E3078` | a change to a binding not declared `var` |
| `E3079` | an assignment to a field not declared `mut` |
| `E3080` | a change through a shared reference `&T` |
| `E3081` | `&mut` written anywhere but a call argument |
| `E3082` | two borrows of overlapping places in one call |
| `E3083` | `&mut` in a type position other than a parameter |
| `E3084` | an exclusive borrow kept in a binding, a result, a closure, or another value |

## Closures capture copies

A function literal captures the bindings around it by copying them. Assigning to a captured name would change only the copy, so the language refuses it with `E3076` and asks for the new value to be returned instead:

```pudu
module Capture

fn main() {
  var base = 10
  let addBase = |n: Int| n + base
  base = 1000
  print("addBase(32) = {addBase(32)}  (captured when made)")
}
```

```output
addBase(32) = 42  (captured when made)
```

## Resources

Resources such as files, sockets, and database connections are released when their owner is done with them. Where release can fail or must happen at a particular point, the standard library gives an explicit `close` and a scoped form — such as `Io.withReader` — that releases the resource however the work inside it ended. A resource a C library hands back is declared with the function that releases it; see [unsafe and foreign code](/docs/foreign-code).
