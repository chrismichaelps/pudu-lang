# Testing

Tests in Pudu are ordinary programs. A test module builds a suite of checks with `Std.Test`, runs it, and reports; `pudu test` finds those modules and runs them. There is no separate test language to learn.

## A first test

```pudu
module PriceTest

import Std.Test as Test

/// A price in cents with a percentage tax added, rounding down.
fn withTax(price: Int, percent: Int) -> Int = price + price * percent / 100

export fn main() -> Int {
  let suite = Test.suite("withTax", &[
      Test.equals("adds ten percent", &withTax(200, 10), &220),
      Test.equals("leaves an untaxed price alone", &withTax(200, 0), &200),
      Test.that("never lowers a price", withTax(50, 5) >= 50),
    ])
  Test.report(&Test.run(&suite))
}
```

Run it with `pudu test PriceTest.pudu`, or run every test under a directory with `pudu test test`. `Test.report` prints each check that failed, with what it expected and what it found, and answers how many held, or the negative of how many did not. `pudu test` reads that number for its verdict and leaves with a status that is `0` only when every suite passed. A program you start with `pudu run` ends with `Test.status` instead, which is that status, and prints `Test.rendered` when it wants the whole report. When `pudu test` is given a directory, it skips helper libraries that have no `main`, since those have nothing to run.

## Kinds of check

| Check | Holds when |
| --- | --- |
| `Test.that(name, condition)` | the condition is true |
| `Test.not(name, condition)` | the condition is false |
| `Test.equals(name, &actual, &expected)` | the two values are equal |
| `Test.differs(name, &left, &right)` | the two values differ |
| `Test.contains(name, &items, value)` | an array contains the value |
| `Test.sameElements(name, &left, &right)` | two arrays hold the same values in any order |
| `Test.succeeded(name, &result)` | a `Result` is `Ok` |
| `Test.errored(name, &result)` | a `Result` is `Err` |
| `Test.present(name, &option)` | an `Option` is `Some` |
| `Test.absent(name, &option)` | an `Option` is `None` |
| `Test.todo(name, reason)` | never: it marks a check still to be written |

Prefer `equals` to `that(name, a == b)`: when it fails, it shows both values rather than only `false`.

## Testing failure

Code that returns a `Result` is tested on both paths:

```pudu
module AgeTest

import Std.Test as Test
import Std.Text as Text

/// An age read from text: a whole number from 0 to 149.
fn parseAge(text: Str) -> Result[Int, Str] {
  match Text.wholeOf(text.trim()) {
    case Some(age) if age >= 0 && age < 150 => Ok(age)
    case Some(_) => Err("out of range")
    case None => Err("not a number")
  }
}

export fn main() -> Int {
  let suite = Test.suite("parseAge", &[
      Test.equals("reads a number between spaces", &parseAge(" 36 "), &Ok(36)),
      Test.errored("refuses words", &parseAge("thirty")),
      Test.equals("says why it refused", &parseAge("400"), &Err("out of range")),
    ])
  Test.report(&Test.run(&suite))
}
```

## Tables of cases

When one check applies to many inputs, write the inputs as data. `Test.each` builds one check per case, named from the case:

```pudu
module LeapTest

import Std.Test as Test

/// The Gregorian rule: every fourth year, except centuries not divisible by 400.
fn isLeap(year: Int) -> Bool {
  (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

/// Years the rule must call leap years.
const LEAP: Array[Int] = [1996, 2000, 2024]

/// Years the rule must call common years.
const COMMON: Array[Int] = [1900, 2023, 2100]

export fn main() -> Int {
  let leap = Test.each(&LEAP, |year: Int| "{year} is a leap year", isLeap)
  let common = Test.each(&COMMON, |year: Int| "{year} is a common year", |year: Int| !isLeap(year))
  Test.report(&Test.run(&Test.suite("isLeap", &leap.concat(common))))
}
```

## Groups

Suites nest. A group gathers suites under a name, and the report counts through every level:

```pudu
module ShopTest

import Std.Test as Test

/// A ten percent discount on orders of 100 or more.
fn discount(total: Int) -> Int = if total >= 100 { total / 10 } else { 0 }

export fn main() -> Int {
  let small = Test.suite("below the threshold", &[Test.equals("no discount at 99", &discount(99), &0)])
  let large = Test.suite("at or above the threshold", &[
      Test.equals("ten percent at 100", &discount(100), &10),
      Test.equals("ten percent at 250", &discount(250), &25),
    ])
  Test.report(&Test.run(&Test.group("discount", &[small, large])))
}
```

## Property checks

A property check states something that should hold for every input, and tries it on many generated ones. When it finds an input that breaks the property, it looks for a simpler one before reporting:

```pudu
module PropertyTest

import Std.Test as Test
import Std.Test.Property as Property

/// The elements of an array in the opposite order.
fn reverse(items: Array[Int]) -> Array[Int] {
  var reversed: Array[Int] = []
  for item in items {
    reversed = [item].concat(reversed)
  }
  reversed
}

/// |n|, the distance of n from zero.
fn absolute(n: Int) -> Int = if n < 0 { -n } else { n }

export fn main() -> Int {
  let suite = Test.suite("properties", &[
      Property.forAllInts("2n = n + n", 42u64, 200, 1000, |n: Int| n * 2 == n + n),
      Property.forAllInts("|n| >= 0", 7u64, 200, 1000, |n: Int| absolute(n) >= 0),
      Test.equals("reverse(reverse(xs)) = xs", &reverse(reverse([1, 2, 3])), &[1, 2, 3]),
    ])
  Test.report(&Test.run(&suite))
}
```

`forAllInts` takes a name, a seed so a failure can be reproduced exactly, how many values to try, and the bound the values stay below.

## Where tests live

`pudu init` puts tests under `test/`, mirroring the modules they test: `src/App/Greeting.pudu` is tested by `test/App/GreetingTest.pudu`. `pudu test` with no path runs everything under `test/`.

A suite that passed without reading a file, a clock, the network or anything else outside the program gives the same answer until its code changes, so `pudu test` remembers it and shows it as `unchanged`. A suite that does reach outside runs every time. `pudu test --rerun` runs all of them, and naming a file runs that file.

Keep most logic in modules that take values and return values, and most tests there too. Code that reads files or the network is tested best by passing it the data it would have read, rather than by reaching the outside world from a test.
