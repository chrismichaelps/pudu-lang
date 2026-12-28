---
date: 2026-12-27
cover: Who stole one cent?
---

# Tests: who stole one cent?

Three friends split a pizza bill of ten dollars, everybody pays, and one cent is missing. A test is how you catch it: a question, together with the answer you already know, that the computer checks for you every time.

## A first test

`Test.equals` takes a name, what the function gave, and what you expected. A suite is a list of tests with a name, `Test.run` asks all the questions, and `Test.rendered` writes the report.

```pudu
module Main

import Std.Io as Io
import Std.Test as Test

fn share(bill: Int, friends: Int) -> Int { bill / friends }

fn main() -> Int {
  let suite = Test.suite("The bill", &[
      Test.equals("four friends", &share(1000, 4), &250),
      Test.equals("three friends", &share(1000, 3), &333),
    ])
  let report = Test.run(&suite)
  let _ = Io.writeLine(Test.rendered(&report))
  Test.status(&report)
}
```

```output
2 passed
```

Make a test fail once, on purpose, by changing the answer you expect. The report then names the test and shows both values, `expected 300, found 250`, and you know that the alarm rings.

## A better question

Both tests pass and the cent is still missing, because three times 333 is 999. What the restaurant cares about is whether everybody together pays the whole bill, so that is the question to ask. `split` gives one number for each friend, and the friends whose number is up to `left` pay one cent more.

```pudu
module Main

import Std.Io as Io
import Std.List as List
import Std.Test as Test

fn split(bill: Int, friends: Int) -> Array[Int] {
  if friends < 1 { return [] }
  let share = bill / friends
  let left = bill % friends
  (1..=friends).map(|friend| {
      if friend <= left { share + 1 } else { share }
    })
}

fn total(parts: Array[Int]) -> Int { List.sumOr(&parts, 0) }

fn main() -> Int {
  let four = total(split(1000, 4))
  let three = total(split(1000, 3))
  let suite = Test.suite("The bill", &[
      Test.equals("four pay it all", &four, &1000),
      Test.equals("three pay it all", &three, &1000),
      Test.equals("an empty table", &split(1000, 0), &[]),
    ])
  let report = Test.run(&suite)
  let _ = Io.writeLine(Test.rendered(&report))
  Test.status(&report)
}
```

```output
3 passed
```

Delete the equals sign in `friend <= left` and run it again: the test that found the cent finds it a second time. The empty table is the strange case. Before the first line of `split` was there, it stopped the program with a division by zero.

## Many tables at once

`Test.each` makes one test for every value of a list. It takes the list, a function that names each test, and a function that answers yes or no.

```pudu
module Main

import Std.Io as Io
import Std.List as List
import Std.Test as Test

fn split(bill: Int, friends: Int) -> Array[Int] {
  if friends < 1 { return [] }
  let share = bill / friends
  let left = bill % friends
  (1..=friends).map(|friend| {
      if friend <= left { share + 1 } else { share }
    })
}

fn total(parts: Array[Int]) -> Int { List.sumOr(&parts, 0) }

fn covered(n: Int) -> Bool { total(split(1000, n)) == 1000 }

fn main() -> Int {
  let sizes = [1, 2, 3, 7, 12]
  let checks = Test.each(&sizes, |n| "table of {n}", covered)
  let report = Test.run(&Test.suite("Every table", &checks))
  let _ = Io.writeLine(Test.rendered(&report))
  Test.status(&report)
}
```

```output
5 passed
```

## Your challenge

Write `tip(bill, percent)`, but write three tests for it first, and make one of them strange. Then make them pass. Everything in this lesson works in the [playground](/playground).

## Keep reading

The chapter on [testing](/docs/testing) covers groups, checks that try many generated values, and where the tests of a project live.
