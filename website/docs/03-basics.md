# Basics

This page covers what every Pudu file is made of: a module, its imports, and the values and functions it declares.

## Modules

Every file begins with exactly one `module` declaration, and the name matches the file's path. `module Shapes.Area` lives in `Shapes/Area.pudu`. A file holds declarations only; nothing runs when a module is loaded.

```pudu
module Greeting

/// The salutation every greeting opens with.
const SALUTATION: Str = "Hello"

/// A greeting addressed to one name.
export fn greet(name: Str) -> Str {
  "{SALUTATION}, {name}!"
}

fn main() {
  print(greet("Pudu"))
}
```

```output
Hello, Pudu!
```

## Imports

Imports are absolute, and there are exactly three forms:

| Form | What it binds |
| --- | --- |
| `import Std.Text` | the module, used as `Std.Text.trim(value)` |
| `import Std.Text as Text` | the module under a shorter name, `Text.trim(value)` |
| `import Std.Option {unwrapOr}` | the named items, used unqualified |

There are no wildcard imports. A reader can always answer "where did this name come from" from the import list alone.

## Visibility

Declarations are private to their module unless they are marked `export`. Exported functions must write out every parameter type and their return type, because other modules depend on that signature.

## Values

| Keyword | Meaning |
| --- | --- |
| `let` | an immutable binding |
| `var` | a binding that may be assigned again |
| `const` | a value computed while the program is compiled |

```pudu
module Values

/// How far the sum below runs.
const N: Int = 10

fn main() {
  let n = N
  var sum = 0
  for k in 1..=n {
    sum = sum + k
  }
  print("1 + 2 + ... + {n} = {sum}")
  print("n(n + 1) / 2     = {n * (n + 1) / 2}")
}
```

```output
1 + 2 + ... + 10 = 55
n(n + 1) / 2     = 55
```

At module scope only `const` is allowed, so a program has no global mutable state. A `const` initialiser runs at compile time and cannot read files, the clock, or anything else outside the program.

## Taking a value apart

A binding can name the parts of a value instead of the value itself. A record is taken apart by
field, a tuple and an array by position, and `..` in an array pattern holds whatever the named
elements did not take:

```pudu
module Apart

/// A point on the integer lattice.
type Point = { x: Int, y: Int }

/// Examination marks, highest first.
const MARKS: Array[Int] = [95, 82, 61, 47]

fn main() {
  let point = Point{x: 3, y: 4}
  let {x, y} = point
  let {x: abscissa} = point
  print("x = {x}, y = {y}, abscissa = {abscissa}")

  let (quotient, remainder) = (17 / 5, 17 % 5)
  print("17 = 5 * {quotient} + {remainder}")

  let [best, second, ..rest] = MARKS
  let [..others, lowest] = MARKS
  print("best = {best}, second = {second}, rest = {rest}")
  print("lowest = {lowest}, after {others.length()} others")

  var {y: height} = point
  height = height + 1
  print("height = {height}, point.y = {point.y}")
}
```

```output
x = 3, y = 4, abscissa = 3
17 = 5 * 3 + 2
best = 95, second = 82, rest = [61, 47]
lowest = 47, after 3 others
height = 5, point.y = 4
```

`var` binds parts that may be assigned again. A pattern here has to be one that always applies: one
that tests a tag, like `Some(value)`, has nowhere to go when it does not match, so it belongs in
`let … else` instead. An array pattern is the exception — it names a length, and an array of another
length stops the program where the binding is.

## Functions

A function names its parameters and their types, and writes its result type after `->`. The body is a block whose last expression is the result, or an expression after `=`:

```pudu
module Arithmetic

/// Twice a number, written as a single expression.
fn double(n: Int) -> Int = n * 2

/// The greatest common divisor, by Euclid's algorithm.
fn gcd(a: Int, b: Int) -> Int {
  if b == 0 { a } else { gcd(b, a % b) }
}

fn main() {
  print("double(21)     = {double(21)}")
  print("gcd(1071, 462) = {gcd(1071, 462)}")
}
```

```output
double(21)     = 42
gcd(1071, 462) = 21
```

Generic functions take type parameters in square brackets:

```pudu
module Generics

/// The first element of a sequence, if it has one.
fn first[T](items: &Array[T]) -> Option[T] {
  if items.length() == 0 { None } else { Some(items[0]) }
}

fn main() {
  let primes = [2, 3, 5]
  let names = ["Ada", "Grace"]
  let none: Array[Int] = []
  print("first(primes) = {first(&primes)}")
  print("first(names)  = {first(&names)}")
  print("first(none)   = {first(&none)}")
}
```

```output
first(primes) = Some(2)
first(names)  = Some("Ada")
first(none)   = None
```

## Text

Strings are UTF-8. An expression in braces inside a string is interpolated, and `\{` or `\}` writes a literal brace:

```pudu
module Text

fn main() {
  let name = "Ada"
  print("Hello, {name}! Your name has {name.length()} letters.")
  print("Braces are written \{like this\}.")
}
```

```output
Hello, Ada! Your name has 3 letters.
Braces are written {like this}.
```

## Comments

- `//` starts a line comment, and `/* ... */` block comments nest.
- `///` above a declaration is its documentation. `pudu doc` reads it, and editors show it on hover.

## Statements and blocks

A statement ends at the end of its line; there are no semicolons. Two statements written on one line are an error. A line continues the previous statement when that line ends with an operator waiting for its right side, or when the next line begins with `.` or `?`:

```pudu
module Lines

fn main() {
  let total = 1 +
    2 +
    3
  let shouted = "quiet"
    .toUpper()
  print("total = {total}, shouted = {shouted}")
}
```

```output
total = 6, shouted = QUIET
```

A block's value is its last expression. `if` and `match` are expressions, so both can produce a value directly.

## Operators

Operators bind in the order of this table, tightest first. Parentheses override it.

| Level | Operators | Associativity |
| --- | --- | --- |
| postfix | calls, indexing, member access, `?`, `.await` | left |
| prefix | `!` `-` `&` `&mut` `~` `*` | prefix |
| multiplicative | `*` `/` `%` `&*` `*\|` | left |
| additive | `+` `-` `&+` `&-` `+\|` `-\|` | left |
| shifts | `<<` `>>` | left |
| bitwise and | `&` | left |
| bitwise xor | `^` | left |
| bitwise or | `\|` | left |
| range | `..` `..=` | none |
| relational | `<` `<=` `>` `>=` `in` | none (does not chain) |
| equality | `==` `!=` | none (does not chain) |
| logical and | `&&` | left |
| logical or | `\|\|` | left |
| assignment | `=` | right |

Bitwise operators sit above the comparisons, so `1 | 2 == 3` reads as `(1 | 2) == 3`. A second comparison in one expression, such as `a < b < c`, `a == b == c` or `a < b in c`, is refused with `E1076`; join the comparisons with `&&` or parenthesize one of them instead.

An operator is refused with `E3119` on a type it is not defined on, so `true + true` is found before the program runs. `+` takes numbers or `Str`, and the other arithmetic operators take numbers. `%`, the shifts and the bitwise operators take integers. The ordering comparisons take numbers, `Str`, `Char`, `Bool` and tuples of them, and `==` and `!=` take any type. `&*`, `&+` and `&-` are wrapping arithmetic, and `*|`, `+|` and `-|` are saturating arithmetic.

## Entry points and exit status

A module that declares `main` is a program, and a module without `main` is a library. A library checks, formats and imports like any other module, but running it is refused: `pudu run`, `pudu explain`, `pudu test` and `pudu build` answer `E2020` with the message that the module has no `main` function, so there is nothing to run. `pudu test` on a directory skips helper libraries that have no `main` and runs the test programs it finds.

A `main` that declares parameters is refused with `E2021`. Command-line arguments are read through `Std.Env` instead, as described in [getting started](/docs/getting-started).

The value `main` produces becomes the program's exit status:

| `main` answers | What it writes | Exit status |
| --- | --- | --- |
| unit, or `Ok(())` | nothing | `0` |
| `Int` | nothing | the integer |
| `Err(e)` | the rendered value of `e` on standard error; anything printed before it stays on standard output | `1` |
| any other value | the rendered value on standard output | `0` |

`print` answers `Result[(), Str]`, so a `main` whose last statement is a `print` exits quietly with status `0`.
