# Functions

Functions are where a Pudu program does its work. This chapter covers declaring them, calling them, giving parameters defaults, passing functions as values, and writing function literals.

## Declaring a function

A function names its parameters with their types and states what it returns:

```pudu
module Area

/// The area of a rectangle with the given sides.
fn rectangleArea(width: Int, height: Int) -> Int {
  width * height
}

fn main() {
  print("rectangleArea(3, 4) = {rectangleArea(3, 4)}")
}
```

```output
rectangleArea(3, 4) = 12
```

The last expression in the body is the result, so there is no `return` in `rectangleArea`. A function that produces nothing useful returns `()`, the unit value, and may leave the return type out when it is not exported.

## Expression bodies

A function whose whole body is one expression can say so with `=`:

```pudu
module Doubling

/// Twice a number.
fn double(n: Int) -> Int = n * 2

/// A number multiplied by itself.
fn square(n: Int) -> Int = n * n

fn main() {
  print("double(square(3)) = {double(square(3))}")
  print("square(double(3)) = {square(double(3))}")
}
```

```output
double(square(3)) = 18
square(double(3)) = 36
```

## Returning early

`return` leaves a function straight away with a value. It reads best at the top of a function, dealing with the special cases before the main work:

```pudu
module Grading

/// The grade a mark out of 100 earns, refusing marks outside that range first.
fn grade(mark: Int) -> Str {
  if mark < 0 || mark > 100 { return "invalid" }
  if mark >= 90 { return "excellent" }
  if mark >= 50 { return "pass" }
  "fail"
}

fn main() {
  for mark in [-5, 95, 70, 31] {
    print("grade({mark}) = {grade(mark)}")
  }
}
```

```output
grade(-5) = invalid
grade(95) = excellent
grade(70) = pass
grade(31) = fail
```

## Default values

A parameter can have a default, used when a call leaves the argument out. Parameters with defaults come after the ones without:

```pudu
module Defaults

/// A greeting, with a salutation and closing mark the caller may override.
fn greet(name: Str, salutation: Str = "Hello", closing: Str = "!") -> Str {
  "{salutation}, {name}{closing}"
}

fn main() {
  print(greet("Ada"))
  print(greet("Ada", "Welcome"))
  print(greet("Ada", "Hi", "."))
}
```

```output
Hello, Ada!
Welcome, Ada!
Hi, Ada.
```

## Recursion

A function may call itself. There is no special syntax, and the recursion ends when a branch stops calling:

```pudu
module Recursion

/// n! = n * (n - 1) * ... * 1, with 0! = 1.
fn factorial(n: Int) -> Int {
  if n <= 1 { 1 } else { n * factorial(n - 1) }
}

/// The Fibonacci sequence: F(0) = 0, F(1) = 1, F(n) = F(n - 1) + F(n - 2).
fn fibonacci(n: Int) -> Int {
  if n < 2 { n } else { fibonacci(n - 1) + fibonacci(n - 2) }
}

fn main() {
  print("factorial(10) = {factorial(10)}")
  print("fibonacci(0..10) = {(0..10).map(|n| fibonacci(n))}")
}
```

```output
factorial(10) = 3628800
fibonacci(0..10) = [0, 1, 1, 2, 3, 5, 8, 13, 21, 34]
```

For long-running work, a loop is usually clearer and uses less memory than deep recursion; the [control flow](/docs/control-flow) chapter covers loops.

## Functions are values

A function can be stored in a binding, passed to another function, and kept in a collection. Its type is written `fn(ParameterTypes) -> Result`:

```pudu
module Composition

/// Twice a number.
fn double(n: Int) -> Int = n * 2

/// One more than a number.
fn successor(n: Int) -> Int = n + 1

/// A function applied to its own result: f(f(x)).
fn applyTwice(f: fn(Int) -> Int, x: Int) -> Int {
  f(f(x))
}

fn main() {
  print("applyTwice(double, 3)    = {applyTwice(double, 3)}")
  print("applyTwice(successor, 3) = {applyTwice(successor, 3)}")

  var value = 5
  for step in [double, successor] {
    value = step(value)
  }
  print("successor(double(5))     = {value}")
}
```

```output
applyTwice(double, 3)    = 12
applyTwice(successor, 3) = 5
successor(double(5))     = 11
```

## Function literals

A function literal is a function written where it is used. The short form, with `=>`, has a single expression as its body; the long form has a block and states its return type:

```pudu
module Literals

/// The first six positive integers.
const NUMBERS: Array[Int] = [1, 2, 3, 4, 5, 6]

fn main() {
  let evens = NUMBERS.filter(fn(n: Int) => n % 2 == 0)
  let described = evens.map(fn(n: Int) -> Str {
    let square = n * n
    "{n}^2 = {square}"
  })
  print("evens = {evens}")
  print("squares: {described.join(", ")}")
}
```

```output
evens = [2, 4, 6]
squares: 2^2 = 4, 4^2 = 16, 6^2 = 36
```

A literal can use the bindings around it. It captures them by copying, so it sees their values as they were when it was written, and it cannot change them:

```pudu
module Capturing

/// A function that adds a fixed amount, captured when the function is made.
fn adder(amount: Int) -> fn(Int) -> Int {
  fn(n: Int) => n + amount
}

fn main() {
  let addTen = adder(10)
  let addOne = adder(1)
  print("addTen(5) = {addTen(5)}")
  print("addOne(5) = {addOne(5)}")
}
```

```output
addTen(5) = 15
addOne(5) = 6
```

`adder` returns a function. Each call makes a new one that remembers its own `amount`.

## The short form

The same literal is written with bars instead of `fn`, which is the form to reach for when the
literal is an argument and the interesting part is the body. The types are usually clear from where
it is used, so they can be left off:

```pudu
module ShortLiterals

/// The first six positive integers.
const NUMBERS: Array[Int] = [1, 2, 3, 4, 5, 6]

/// A function composed with itself.
fn twice(f: fn(Int) -> Int) -> fn(Int) -> Int { |x| f(f(x)) }

fn main() {
  print("evens   = {NUMBERS.filter(|n| n % 2 == 0)}")
  print("doubled = {NUMBERS.map(|n| n * 2)}")
  print("sum     = {NUMBERS.reduce(|total, n| total + n, 0)}")

  let triple = |n: Int| -> Int { n * 3 }
  let seven = || 7
  let nextSquare = |n| {
    let square = n * n
    square + 1
  }
  print("triple(2) = {triple(2)}, seven() = {seven()}, nextSquare(3) = {nextSquare(3)}")
  print("twice(|n| n + 3)(1) = {twice(|n| n + 3)(1)}")
}
```

```output
evens   = [2, 4, 6]
doubled = [2, 4, 6, 8, 10, 12]
sum     = 21
triple(2) = 6, seven() = 7, nextSquare(3) = 10
twice(|n| n + 3)(1) = 7
```

`|x| body` and `fn(x) => body` build the same value; nothing can tell them apart afterwards. `||` is
the literal that takes nothing — the two bars written together. `async` goes in front of either form.

Because a bar is also the operator that joins two values, a literal that begins a line is read as a
new statement rather than as a continuation of the line above. That is what lets a literal be the
last expression of a block, which is where one most often goes:

```pudu
module LiteralResult

/// A function that adds twice the step it was made with.
fn stepper(step: Int) -> fn(Int) -> Int {
  let stride = step * 2
  |n| n + stride
}

fn main() {
  print("stepper(5)(1) = {stepper(5)(1)}")
}
```

```output
stepper(5)(1) = 11
```

A literal holds on to the names it mentions, and only those. `stepper` keeps `stride` because the
literal uses it; anything else in scope is free to be collected as soon as the function returns.

## Generic functions

A function can work for many types by naming a type parameter in square brackets. The compiler works out the type at each call:

```pudu
module Generic

/// The first element of a sequence, or the fallback when it is empty.
fn firstOr[T](items: &Array[T], fallback: T) -> T {
  if items.isEmpty() { fallback } else { items[0] }
}

/// Two values of any types, held together.
fn pair[A, B](left: A, right: B) -> (A, B) {
  (left, right)
}

fn main() {
  let empty: Array[Str] = []
  print("firstOr([7, 8, 9], 0) = {firstOr(&[7, 8, 9], 0)}")
  print("firstOr([], \"none\")   = {firstOr(&empty, "none")}")
  print("pair(\"age\", 36)       = {pair("age", 36)}")
}
```

```output
firstOr([7, 8, 9], 0) = 7
firstOr([], "none")   = none
pair("age", 36)       = ("age", 36)
```

A type parameter can also require behaviour, such as `T: Ord` for values that can be compared. That is covered with [traits](/docs/traits).

## Parameters that change what they are given

A parameter normally receives a copy of a value or a read-only borrow of it. A parameter typed `&mut T` may change the caller's value, and the caller writes `&mut` to agree:

```pudu
module Changing

/// Exchanges the values two variables hold.
fn swap(a: &mut Int, b: &mut Int) {
  let held = *a
  *a = *b
  *b = held
}

fn main() {
  var left = 1
  var right = 2
  swap(&mut left, &mut right)
  print("left = {left}, right = {right}")
}
```

```output
left = 2, right = 1
```

The [ownership](/docs/ownership) chapter explains borrowing in full.

## Exported functions

A function marked `export` can be imported by other modules. Its parameter types and return type must be written out, because other modules are checked against its signature alone.
