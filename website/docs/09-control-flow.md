# Control flow

Pudu's control flow is made of expressions: `if` and `match` produce values, and a `loop` can produce the value it was searching for.

## if

`if` is an expression. Every branch that can be reached must produce the same type:

```pudu
module Grades

/// The letter grade a mark out of 100 earns.
fn letter(mark: Int) -> Str {
  if mark >= 90 { "A" } else if mark >= 80 { "B" } else { "C" }
}

fn main() {
  for mark in [95, 84, 70] {
    print("letter({mark}) = {letter(mark)}")
  }
}
```

```output
letter(95) = A
letter(84) = B
letter(70) = C
```

## match

`match` compares a value against patterns, top to bottom, and runs the first arm that fits. Every arm starts with `case`, and an arm may add a guard with `if`. A `match` must cover every shape the value can have:

```pudu
module Matching

/// A description of a mark that may not have been recorded.
fn describe(mark: Option[Int]) -> Str {
  match mark {
    case Some(m) if m >= 90 => "excellent"
    case Some(m) => "scored {m}"
    case None => "no mark recorded"
  }
}

fn main() {
  for mark in [Some(95), Some(70), None] {
    print("describe({mark}) = {describe(mark)}")
  }
}
```

```output
describe(Some(95)) = excellent
describe(Some(70)) = scored 70
describe(None) = no mark recorded
```

Patterns include literals, ranges such as `1..=9`, alternatives joined with `|`, tuples, records, and variants. `_` matches anything and binds nothing.

## if let

`if let` tests one pattern without writing a whole `match`. The names it binds exist only inside its block:

```pudu
module Lookup

/// The first mark below the pass line, if any.
fn firstFailing(marks: &Array[Int]) -> Option[Int] {
  for mark in *marks {
    if mark < 60 { return Some(mark) }
  }
  None
}

fn main() {
  if let Some(mark) = firstFailing(&[95, 82, 47, 30]) {
    print("first failing mark: {mark}")
  } else {
    print("everyone passed")
  }
}
```

```output
first failing mark: 47
```

## let … else

`let PATTERN = value else { ... }` binds a pattern for the rest of the block. The `else` block runs when the pattern does not match, and it must leave — with `return`, `break`, or `continue` — so every line after it can rely on the binding:

```pudu
module Early

import Std.Text as Text

/// The port written in a setting, or 0 when it is not a whole number.
fn portOf(setting: Str) -> Int {
  let Some(port) = Text.wholeOf(setting) else { return 0 }
  port
}

fn main() {
  print("portOf(\"8080\") = {portOf("8080")}")
  print("portOf(\"http\") = {portOf("http")}")
}
```

```output
portOf("8080") = 8080
portOf("http") = 0
```

## Loops

| Loop | Runs |
| --- | --- |
| `while condition { ... }` | while the condition holds |
| `while let PATTERN = value { ... }` | while the pattern matches |
| `for item in collection { ... }` | once for each item |
| `loop { ... }` | until a `break` |

`for` walks arrays, text (one `Char` at a time), sets, maps (as `(key, value)` pairs), and any type that implements `Std.Iter.Sequence`. A `loop` is an expression whose value is what its `break` carries:

```pudu
module Collatz

/// The number of steps the Collatz map takes to reach 1 from n.
fn collatzSteps(n: Int) -> Int {
  var value = n
  var steps = 0
  while value != 1 {
    value = if value % 2 == 0 { value / 2 } else { 3 * value + 1 }
    steps = steps + 1
  }
  steps
}

fn main() {
  for n in [1, 6, 7, 27] {
    print("collatzSteps({n}) = {collatzSteps(n)}")
  }

  var power = 1
  let firstAboveThousand = loop {
    power = power * 2
    if power > 1000 { break power }
  }
  print("first power of two above 1000 = {firstAboveThousand}")
}
```

```output
collatzSteps(1) = 0
collatzSteps(6) = 8
collatzSteps(7) = 16
collatzSteps(27) = 111
first power of two above 1000 = 1024
```

## Labels

`break` and `continue` act on the nearest loop. A label written `@name` before a loop lets an inner loop leave an outer one:

```pudu
module Labels

/// The first pair (row, column) of a multiplication table whose product is the target.
fn firstFactorPair(target: Int, size: Int) -> Option[(Int, Int)] {
  var found = None
  @rows for row in 1..=size {
    for column in 1..=size {
      if row * column == target {
        found = Some((row, column))
        break @rows
      }
    }
  }
  found
}

fn main() {
  print("firstFactorPair(6, 9)  = {firstFactorPair(6, 9)}")
  print("firstFactorPair(97, 9) = {firstFactorPair(97, 9)}")
}
```

```output
firstFactorPair(6, 9)  = Some((1, 6))
firstFactorPair(97, 9) = None
```
