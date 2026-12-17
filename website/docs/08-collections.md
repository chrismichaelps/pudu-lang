# Collections

Most programs hold many values at once. Pudu has three built-in collections — arrays, maps, and sets — and the standard library adds more for special shapes of data. This chapter covers the three you will use every day.

| Collection | Holds | Written |
| --- | --- | --- |
| `Array[T]` | values in order, reached by position | `[1, 2, 3]` |
| `Map[K, V]` | values reached by a key, kept in key order | `mapOf([("ada", 36)])` |
| `Set[T]` | distinct values, kept in order | `#{"red", "green"}` |

Collection operations answer new collections rather than changing the old one. Binding the result to a `var` is how a collection grows over time.

## Arrays

An array holds values of one type in order. `items[i]` reads the value at a position, counting from zero:

```pudu
module Arrays

import Std.List as List

/// The first four primes.
const PRIMES: Array[Int] = [2, 3, 5, 7]

fn main() {
  print("PRIMES[0]               = {PRIMES[0]}")
  print("List.get(PRIMES, 9)     = {List.get(&PRIMES, 9)}")
  print("PRIMES.push(11)         = {PRIMES.push(11)}")
  print("PRIMES.concat([11, 13]) = {PRIMES.concat([11, 13])}")
  print("PRIMES.contains(5)      = {PRIMES.contains(5)}")
  print("PRIMES.length()         = {PRIMES.length()}")
}
```

```output
PRIMES[0]               = 2
List.get(PRIMES, 9)     = None
PRIMES.push(11)         = [2, 3, 5, 7, 11]
PRIMES.concat([11, 13]) = [2, 3, 5, 7, 11, 13]
PRIMES.contains(5)      = true
PRIMES.length()         = 4
```

`push` answered a new array, so `PRIMES` still has four elements. Reading a position that is not there stops the program, whether it is written `items[i]` or `items.get(i)`. When a position might be missing, `List.get(&items, i)` from `Std.List` answers an `Option` instead: `None` for a position past the end.

## Ranges and slices

A range is two ends written with `..`, or `..=` when the last value is included. It is a value: it
can be named, passed to a function, and asked questions. It does not build the numbers it covers, so
a range over millions of values costs the same as a range over three:

```pudu
module Ranges

fn main() {
  let halfOpen = 1..4
  let closed = 1..=4
  print("1..4                  = {halfOpen.toArray()}")
  print("1..=4                 = {closed.toArray()}")
  print("(1..4).map(|n| n * n) = {halfOpen.map(|n| n * n)}")
  print("(1..=4).sum()         = {closed.sum()}")
  print("(0..1000).sum()       = {(0..1000).sum()}")
}
```

```output
1..4                  = [1, 2, 3]
1..=4                 = [1, 2, 3, 4]
(1..4).map(|n| n * n) = [1, 4, 9]
(1..=4).sum()         = 10
(0..1000).sum()       = 499500
```

Indexing with a range reads a stretch rather than one value. Either end may be left off, and the
value being indexed supplies the one that is missing:

```pudu
module Slices

/// The first five primes: the sequence every slice below is taken from.
const PRIMES: Array[Int] = [2, 3, 5, 7, 11]

fn main() {
  print("PRIMES[1..3]  = {PRIMES[1..3]}")
  print("PRIMES[1..=3] = {PRIMES[1..=3]}")
  print("PRIMES[..2]   = {PRIMES[..2]}")
  print("PRIMES[2..]   = {PRIMES[2..]}")
  print("PRIMES[..]    = {PRIMES[..]}")
  print("\"hello world\"[0..5] = {"hello world"[0..5]}")
}
```

```output
PRIMES[1..3]  = [3, 5]
PRIMES[1..=3] = [3, 5, 7]
PRIMES[..2]   = [2, 3]
PRIMES[2..]   = [5, 7, 11]
PRIMES[..]    = [2, 3, 5, 7, 11]
"hello world"[0..5] = hello
```

A slice that reaches past the end stops the program, the same way reading a position that is not
there does. It is not quietly shortened, because a shorter answer would hide the arithmetic that
asked for too much.

## Several indices

`value[i, j]` is one indexing with two indices, and it may take any number of them:
`cube[x, y, z]`, or a dozen. It is not `value[i][j]`, which indexes `value` and then indexes the
element that came back. The two are different operations and neither is turned into the other.

Built-in arrays, strings and tuples take one index. `grid[0, 1]` on an `Array[Array[Int]]` is
refused with `E3115`, whose help names `grid[0][1]` for indexing the inner array.

A type joins `[]` by implementing `Std.Index.Index[K, V]`, whose `index(self: &Self, key: K) -> V`
answers what `value[...]` reads, and `Std.Index.IndexMut[K, V]`, whose
`setIndex(self: &mut Self, key: K, value: V)` performs `value[...] = item`. These two traits work
wherever the type is used, without an import. The same reads and writes work in the interpreter and in native builds. The key holds the indices:

| `K` | `value[i]` | `value[i, j, ...]` |
| --- | --- | --- |
| a tuple `(A, B, ...)` | `i` itself, which may be a tuple | a tuple of exactly that many indices |
| `Array[I]` | `[i]` | the array of every index |
| anything else | `i` itself | refused with `E3116` |

A tuple lets each position have its own type and fixes how many there are. An array serves a
container whose number of dimensions is only known when it runs, such as `Std.MdSpan`:

```pudu
module Matrices

import Std.Index {Index, IndexMut}
import Std.MdSpan as MdSpan

/// A matrix of whole numbers, stored row by row.
type Matrix = { columns: Int, mut cells: Array[Int] }

impl Index[(Int, Int), Int] for Matrix {
  fn index(self: &Self, key: (Int, Int)) -> Int {
    let (row, column) = key
    self.cells[row * self.columns + column]
  }
}

impl IndexMut[(Int, Int), Int] for Matrix {
  fn setIndex(self: &mut Self, key: (Int, Int), value: Int) -> () {
    let (row, column) = key
    self.cells[row * self.columns + column] = value
  }
}

fn main() {
  var m = Matrix{columns: 2, cells: [1, 2, 3, 4]}
  m[0, 1] = m[1, 0] + 10
  print("m.cells = {m.cells}")

  match MdSpan.rowMajor([1, 2, 3, 4, 5, 6, 7, 8], [2, 2, 2]) {
    case Some(cube) => print("cube[1, 0, 1] = {cube[1, 0, 1]}")
    case None => print("the shape does not fit the data")
  }
}
```

```output
m.cells = [1, 13, 3, 4]
cube[1, 0, 1] = 6
```

The target runs first, then each index from left to right, then the assigned value, each once.
`index` answers a value, so an element read through `[]` is a copy: `grid[0, 1] = item` replaces
the whole element through `setIndex`, while assigning a field of it, or lending it with `&mut`, is
refused with `E3117`. An array's elements stay places as before.

Built-in indexing is unchanged by any of this. On a type of your own, `value[...]` costs one call
to `index` or `setIndex`, plus building the key: nothing for one index, one tuple or array for
several.

## Building an array step by step

A `var` holding an array grows one value at a time:

```pudu
module Building

/// The perfect squares below a limit, in increasing order.
fn squaresBelow(limit: Int) -> Array[Int] {
  var squares: Array[Int] = []
  var n = 1
  while n * n < limit {
    squares = squares.push(n * n)
    n = n + 1
  }
  squares
}

fn main() {
  print("squaresBelow(30) = {squaresBelow(30)}")
}
```

```output
squaresBelow(30) = [1, 4, 9, 16, 25]
```

An empty array needs its type written, `Array[Int]`, because there is nothing in it for the compiler to learn the type from.

## Transforming arrays

`map`, `filter`, and `reduce` take a function and apply it across an array:

```pudu
module Transforming

/// One line of a café bill.
type Line = { item: Str, price: Int, quantity: Int }

/// What one line costs.
fn cost(line: Line) -> Int = line.price * line.quantity

fn main() {
  let bill = [
    Line{item: "tea", price: 4, quantity: 3},
    Line{item: "cake", price: 6, quantity: 1},
    Line{item: "coffee", price: 5, quantity: 2},
  ]
  let costs = bill.map(cost)
  let shared = bill.filter(|line| line.quantity > 1).map(|line| line.item)
  print("costs   = {costs}")
  print("shared  = {shared}")
  print("total   = {costs.reduce(|sum, c| sum + c, 0)}")
}
```

```output
costs   = [12, 6, 10]
shared  = ["tea", "coffee"]
total   = 28
```

## Std.List

[Std.List](/module/Std.List) holds dozens more operations on arrays: sorting, searching, grouping, and combining.

```pudu
module Lists

import Std.List as List

/// Examination marks, in the order they were handed in.
const MARKS: Array[Int] = [72, 95, 88, 61, 95]

fn main() {
  print("sorted       = {List.sorted(&MARKS)}")
  print("maximum      = {List.maximum(&MARKS)}")
  print("passing (70) = {List.countWhere(&MARKS, |m| m >= 70)}")
  print("distinct     = {List.distinct(&MARKS)}")
  print("zip          = {List.zip(&["Ada", "Grace"], &[95, 88])}")
}
```

```output
sorted       = [61, 72, 88, 95, 95]
maximum      = Some(95)
passing (70) = 4
distinct     = [72, 95, 88, 61]
zip          = [("Ada", 95), ("Grace", 88)]
```

| Function | Answers |
| --- | --- |
| `List.sorted(&items)` | the items in ascending order |
| `List.sortOn(&items, key)` | the items ordered by a key drawn from each |
| `List.find(&items, test)` | the first item the test accepts, or `None` |
| `List.fold(&items, combine, start)` | every item combined into one value |
| `List.partition(&items, test)` | the items the test accepts and the ones it rejects |
| `List.range(from, to)` | the whole numbers from `from` up to `to` |

## Maps

A map stores a value under each key. `get` answers an `Option`, because the key may have no entry:

```pudu
module Maps

import Std.Map as Map

fn main() {
  let born = mapOf([("Ada", 1815), ("Grace", 1906)]).insert("Alan", 1912)
  print("born.get(\"Ada\")      = {born.get("Ada")}")
  print("born.get(\"Linus\")    = {born.get("Linus")}")
  print("getOr(\"Linus\", 0)    = {Map.getOr(&born, "Linus", 0)}")
  print("keys()               = {born.keys()}")
  print("remove(\"Grace\")      = {born.remove("Grace").keys()}")
}
```

```output
born.get("Ada")      = Some(1815)
born.get("Linus")    = None
getOr("Linus", 0)    = 0
keys()               = ["Ada", "Alan", "Grace"]
remove("Grace")      = ["Ada", "Alan"]
```

Keys are kept in order, so `keys()` and a `for` loop visit them sorted. A `for` loop over a map walks `(key, value)` pairs:

```pudu
module Counting

import Std.Map as Map

/// How many times each word occurs in a sentence.
fn frequencies(sentence: Str) -> Map[Str, Int] {
  var counts: Map[Str, Int] = mapOf([])
  for word in sentence.split(" ") {
    counts = counts.insert(word, Map.getOr(&counts, word, 0) + 1)
  }
  counts
}

/// The sentence whose words are counted.
const SENTENCE: Str = "the cat saw the other cat"

fn main() {
  for (word, count) in frequencies(SENTENCE) {
    print("{word}: {count}")
  }
  print("same as Map.tally: {frequencies(SENTENCE) == Map.tally(&SENTENCE.split(" "))}")
}
```

```output
cat: 2
other: 1
saw: 1
the: 2
same as Map.tally: true
```

## Sets

A set holds each value at most once. `in` asks whether a value is a member:

```pudu
module Sets

/// Colours of a sunset.
const WARM: Set[Str] = #{"red", "orange", "yellow"}

/// Colours of a flag.
const FLAG: Set[Str] = #{"red", "white", "blue"}

fn main() {
  print("WARM ∩ FLAG = {WARM.intersect(FLAG)}")
  print("WARM ∪ FLAG = {WARM.union(FLAG)}")
  print("WARM ∖ FLAG = {WARM.difference(FLAG)}")
  print("\"green\" in WARM = {"green" in WARM}")
}
```

```output
WARM ∩ FLAG = #{"red"}
WARM ∪ FLAG = #{"blue", "orange", "red", "white", "yellow"}
WARM ∖ FLAG = #{"orange", "yellow"}
"green" in WARM = false
```

## Choosing a collection

- Reach for an **array** when order matters or you will walk every value.
- Reach for a **map** when you look values up by something other than their position.
- Reach for a **set** when all you need to know is whether something is there.

The standard library has more specialised collections when these three do not fit — double-ended queues, priority queues, hash maps, tries, and graphs. The [standard library](/docs/standard-library) chapter maps them out.
