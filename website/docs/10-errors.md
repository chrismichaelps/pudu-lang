# Errors

Pudu has no exceptions. Work that can fail says so in its type, and the caller decides what happens next.

## Result

A function that can fail returns `Result[T, E]`: `Ok(value)` when it succeeded and `Err(problem)` when it did not. The problem can be any type, and a sum type of the ways the work can fail is usually the most useful one:

```pudu
module Settings

import Std.Text as Text

/// What can be wrong with a setting.
type SettingError = | Missing(Str) | NotANumber(Str)

/// The port a setting names.
fn portFrom(text: Str) -> Result[Int, SettingError] {
  if text.isEmpty() { return Err(Missing("port")) }
  match Text.wholeOf(text) {
    case Some(port) => Ok(port)
    case None => Err(NotANumber(text))
  }
}

/// The address a service listens on, failing with its port's error.
fn address(host: Str, port: Str) -> Result[Str, SettingError] {
  let number = portFrom(port)?
  Ok("{host}:{number}")
}

/// A sentence for each outcome.
fn explain(outcome: Result[Str, SettingError]) -> Str {
  match outcome {
    case Ok(at) => "listening on {at}"
    case Err(Missing(name)) => "missing setting: {name}"
    case Err(NotANumber(text)) => "not a number: {text}"
  }
}

fn main() {
  for port in ["8080", "", "http"] {
    print(explain(address("127.0.0.1", port)))
  }
}
```

```output
listening on 127.0.0.1:8080
missing setting: port
not a number: http
```

## The ? operator

A `?` after a `Result` gives the value inside `Ok`, or returns the `Err` from the current function straight away. In `address` above, `portFrom(port) ?` either yields the port or ends `address` with the same error.

`?` works the same way on `Option` inside a function that returns `Option`: `Some(value)?` gives the value, and `None?` returns `None`. Which one is meant comes from the function's own return type.

```pudu
module Chains

import Std.Text as Text

/// The sum of two whole numbers written as text, if both are whole numbers.
fn sum(left: Str, right: Str) -> Option[Int] {
  let a = Text.wholeOf(left)?
  let b = Text.wholeOf(right)?
  Some(a + b)
}

fn main() {
  print("sum(\"2\", \"40\") = {sum("2", "40")}")
  print("sum(\"2\", \"x\")  = {sum("2", "x")}")
}
```

```output
sum("2", "40") = Some(42)
sum("2", "x")  = None
```

## Working with results

`Std.Result` and `Std.Option` hold the helpers for the common cases:

| Helper | Does |
| --- | --- |
| `Result.unwrapOr(result, fallback)` | the value, or a fallback when it failed |
| `Result.mapErr(result, change)` | the same result with its error changed |
| `Result.isOk(&result)` | whether it succeeded |
| `Option.unwrapOr(option, fallback)` | the value, or a fallback when it is absent |

## Effects return results too

Reading a file, reading an environment variable, and every other effect that can fail answers a `Result` rather than stopping the program. The caller decides what a failure means, and a `match` or the `?` operator makes that decision visible in the code.

## Panics

A panic stops the program. It is reserved for a broken internal invariant — an index outside an array, a fixed-width number that no longer fits — never for an ordinary failure such as a missing file or bad input. Anything a caller could reasonably handle is a `Result`.
