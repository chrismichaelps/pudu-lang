# Text

Text in Pudu is the `Str` type: a sequence of Unicode characters stored as UTF-8. A single character is a `Char`. This chapter covers writing text, placing values inside it, and the everyday operations on it.

## Writing text

Text is written between double quotes. A backslash writes a character that would otherwise end or change the text:

| Escape | Character |
| --- | --- |
| `\n` | a line break |
| `\t` | a tab |
| `\"` | a double quote |
| `\\` | a backslash |
| `\{` and `\}` | braces, when they are not an interpolation |

A `Char` is written between single quotes: `'a'`, `'\n'`.

## Placing values inside text

An expression between braces inside text is evaluated and written in its place. Any value can be placed, and the expression can be more than a name:

```pudu
module Interpolation

fn main() {
  let name = "Ada"
  let year = 1843
  print("{name} published her notes in {year}, {2024 - year} years before 2024.")
  print("A set is written \{1, 2, 3\}.")
}
```

```output
Ada published her notes in 1843, 181 years before 2024.
A set is written {1, 2, 3}.
```

Text can also be joined with `+`, which is handy when the pieces are already values: `first + " " + last`.

## Turning any value into text

Every value has a `toText()` method that answers it as text, the same text interpolation writes. Numbers, booleans, collections, records, and variants all have one, so building a message never needs to know which kind of value is in hand:

```pudu
module ToText

/// A point on the integer lattice.
type Point = { x: Int, y: Int }

fn main() {
  let count = 3
  let ratio = 0.5
  print(count.toText() + " of " + [1, 2, 3].length().toText() + " at " + ratio.toText())
  print(Point{x: 1, y: 2}.toText())
  print(true.toText())
}
```

```output
3 of 3 at 0.5
Point{x: 1, y: 2}
true
```

Text inside a collection or a record keeps its quotes, so `["a"].toText()` is `["a"]`. A type that wants to be written its own way implements a `toText` method, and that implementation is used instead. Bytes are the one exception: `bytes.toText()` answers an `Option`, because not every run of bytes is valid text.

## Asking questions about text

```pudu
module Questions

/// The title every question below is asked of.
const TITLE: Str = "The Analytical Engine"

fn main() {
  print("length()              = {TITLE.length()}")
  print("isEmpty()             = {TITLE.isEmpty()}")
  print("contains(\"Engine\")    = {TITLE.contains("Engine")}")
  print("startsWith(\"The\")     = {TITLE.startsWith("The")}")
  print("endsWith(\"Engine\")    = {TITLE.endsWith("Engine")}")
  print("indexOf(\"Analytical\") = {TITLE.indexOf("Analytical")}")
  print("indexOf(\"Difference\") = {TITLE.indexOf("Difference")}")
}
```

```output
length()              = 21
isEmpty()             = false
contains("Engine")    = true
startsWith("The")     = true
endsWith("Engine")    = true
indexOf("Analytical") = 4
indexOf("Difference") = -1
```

`length()` counts characters, not bytes, so `"héllo".length()` is `5`. `indexOf` answers `-1` when the text does not occur.

## Changing text

Text never changes in place. Every operation answers new text and leaves the original as it was:

```pudu
module Changes

fn main() {
  let tidy = "  Hello, World  ".trim()
  print("trim()                    = {tidy}")
  print("toUpper()                 = {tidy.toUpper()}")
  print("toLower()                 = {tidy.toLower()}")
  print("replace(\"World\", \"Pudu\")  = {tidy.replace("World", "Pudu")}")
  print("take(5)                   = {tidy.take(5)}")
  print("drop(7)                   = {tidy.drop(7)}")
  print("slice(2, 5)               = {tidy.slice(2, 5)}")
  print("\"ha\".repeat(3)            = {"ha".repeat(3)}")
}
```

```output
trim()                    = Hello, World
toUpper()                 = HELLO, WORLD
toLower()                 = hello, world
replace("World", "Pudu")  = Hello, Pudu
take(5)                   = Hello
drop(7)                   = World
slice(2, 5)               = llo
"ha".repeat(3)            = hahaha
```

## Splitting and joining

`split` breaks text on a separator, and `join` on an array puts pieces back together. `lines` splits on line breaks:

```pudu
module Splitting

import Std.Text as Text

fn main() {
  let names = "ada,grace,alan".split(",")
  print("split(\",\")    = {names}")
  print("join(\" and \") = {names.join(" and ")}")
  print("lines()       = {"roses are red\nviolets are blue".lines()}")
  print("Text.words    = {Text.words("the quick  brown fox")}")
}
```

```output
split(",")    = ["ada", "grace", "alan"]
join(" and ") = ada and grace and alan
lines()       = ["roses are red", "violets are blue"]
Text.words    = ["the", "quick", "brown", "fox"]
```

## Characters

`chars()` answers every character of a text, and `for` walks text one character at a time. Characters compare in Unicode order, and `code()` gives a character's number:

```pudu
module Characters

/// The vowels of the English alphabet.
const VOWELS: Set[Char] = #{'a', 'e', 'i', 'o', 'u'}

/// Whether a character is a decimal digit.
fn isDigit(c: Char) -> Bool = c >= '0' && c <= '9'

fn main() {
  var vowels = 0
  var digits = 0
  for c in "pudu 2026" {
    if c in VOWELS { vowels = vowels + 1 }
    if isDigit(c) { digits = digits + 1 }
  }
  print("\"pudu 2026\" has {vowels} vowels and {digits} digits")
  print("\"abc\".chars() = {"abc".chars()}")
  print("'A'.code()    = {'A'.code()}")
}
```

```output
"pudu 2026" has 2 vowels and 4 digits
"abc".chars() = ['a', 'b', 'c']
'A'.code()    = 65
```

## Reading numbers from text

Text that should be a number is read with `Std.Text`. The answer is an `Option`, because the text may not be a number at all:

```pudu
module Ports

import Std.Text as Text

/// The port a service listens on when none is configured.
const DEFAULT_PORT: Int = 8080

/// The port written in a setting, or the default when it is not a whole number.
fn portFrom(written: Str) -> Int {
  match Text.wholeOf(written.trim()) {
    case Some(port) => port
    case None => DEFAULT_PORT
  }
}

fn main() {
  print("portFrom(\" 3000 \") = {portFrom(" 3000 ")}")
  print("portFrom(\"http\")   = {portFrom("http")}")
}
```

```output
portFrom(" 3000 ") = 3000
portFrom("http")   = 8080
```

Text also reads itself as a number. `toInt()`, `toFloat()`, and `toDecimal()` each answer an `Option`, and each reads the whole text: a sign, the digits, and nothing more, so trim first when the text may carry spaces.

```pudu
module ReadingNumbers

fn main() {
  print("\"0.25\".toFloat()      = {"0.25".toFloat()}")
  print("\"1e3\".toFloat()       = {"1e3".toFloat()}")
  print("\"19.90\".toDecimal()   = {"19.90".toDecimal()}")
  print("\"12 apples\".toInt()   = {"12 apples".toInt()}")
}
```

```output
"0.25".toFloat()      = Some(0.25)
"1e3".toFloat()       = Some(1000.0)
"19.90".toDecimal()   = Some(19.90)
"12 apples".toInt()   = None
```

Going the other way, any value placed inside text is written as text: `"{3000}"` is `"3000"`.

## Std.Text

The built-in methods cover the everyday work. [Std.Text](/module/Std.Text) adds the rest, as functions that take the text as their first argument:

| Function | Answers |
| --- | --- |
| `Text.wholeOf(text)` | the whole number the text spells, or `None` |
| `Text.words(text)` | the words, split on spaces |
| `Text.capitalize(text)` | the text with its first character in upper case |
| `Text.padLeft(text, width, fill)` | the text padded on the left to a width |
| `Text.countOccurrences(text, needle)` | how many times a needle occurs |
| `Text.isBlank(text)` | whether the text holds only whitespace |

```pudu
module Formatting

import Std.Text as Text

/// One row of a score table: the name dotted out to eight columns, the score right-aligned in four.
fn row(name: Str, score: Int) -> Str {
  Text.padRight(Text.capitalize(name), 8, ".") + Text.padLeft("{score}", 4, " ")
}

fn main() {
  print(row("ada", 95))
  print(row("grace", 100))
}
```

```output
Ada.....  95
Grace... 100
```
