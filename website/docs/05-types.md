# Types

Every value in Pudu has one type, known when the program is compiled. This page covers the built-in types, the types a program declares, and the collections the language provides.

## Built-in types

| Type | Values |
| --- | --- |
| `Int`, `UInt` | whole numbers the width of the target machine |
| `Int8` … `Int128`, `UInt8` … `UInt128` | whole numbers of a fixed width |
| `Float32`, `Float64` | floating-point numbers; `Float` is `Float64` |
| `Decimal` | exact base-ten numbers, written `1.5d` |
| `BigInt` | whole numbers of any size |
| `Bool` | `true` and `false` |
| `Char` | one Unicode scalar value, written `'a'` |
| `Str` | UTF-8 text |
| `()` | the unit value, for results that carry nothing |

Fixed-width arithmetic is checked: `+`, `-`, and `*` stop the program with a diagnostic naming the type rather than wrapping around. The wrapping operators `&+ &- &*` and the saturating operators `+| -| *|` are there when that is what you mean. A literal may carry its width, as in `255u8` or `1.5f32`. [Numbers](/docs/numbers) covers each of these in depth.

## Records

A record type names its fields. A record is built by naming the type and every field:

```pudu
module Records

/// A member of a library, identified by number.
type Member = { id: Int, name: Str, email: Str }

fn main() {
  let ada = Member{id: 1, name: "Ada", email: "ada@example.com"}
  let renamed = Member{..ada, name: "Ada Lovelace"}
  print("ada     = {ada}")
  print("renamed = {renamed}")
}
```

```output
ada     = Member{id: 1, name: "Ada", email: "ada@example.com"}
renamed = Member{id: 1, name: "Ada Lovelace", email: "ada@example.com"}
```

`User{..ada, name: n}` builds a copy of `ada` with one field replaced, so changing one field never means writing out all the others. Fields are immutable unless the type marks them `mut`.

## Sum types

A sum type lists the shapes a value can take. Each variant may carry values:

```pudu
module Shapes

/// A point in the Euclidean plane.
type Point = { x: Float64, y: Float64 }

/// A circle by centre and radius, or an axis-aligned rectangle by two corners.
type Shape =
  | Circle(Point, Float64)
  | Rectangle(Point, Point)

const PI: Float64 = 3.141592653589793

/// The area each kind of shape encloses.
fn area(shape: &Shape) -> Float64 {
  match shape {
    case Circle(_, radius) => PI * radius * radius
    case Rectangle(low, high) => (high.x - low.x) * (high.y - low.y)
  }
}

fn main() {
  let origin = Point{x: 0.0, y: 0.0}
  for shape in [Circle(origin, 1.0), Rectangle(origin, Point{x: 2.0, y: 3.0})] {
    print("area({shape}) = {area(&shape)}")
  }
}
```

```output
area(Circle(Point{x: 0.0, y: 0.0}, 1.0)) = 3.141592653589793
area(Rectangle(Point{x: 0.0, y: 0.0}, Point{x: 2.0, y: 3.0})) = 6.0
```

A variant can also name what it carries, written `Circle{ radius: Float64 }`. It is then built as `Circle{radius: 2.0}` and matched as `case Circle{radius}`.

## Option and Result

Two sum types appear in almost every program:

- `Option[T]` is `Some(value)` or `None`. It is how Pudu writes a value that may be absent; no ordinary type can hold `null`.
- `Result[T, E]` is `Ok(value)` or `Err(problem)`. It is how Pudu writes work that may fail. See [Errors](/docs/errors).

Because they are ordinary sum types, their helpers are module functions rather than methods: `Option.unwrapOr(value, fallback)`, from `Std.Option`.

## Generic types

A type may take type parameters, in square brackets:

```pudu
module Pairs

/// Two values of possibly different types.
type Pair[A, B] = { first: A, second: B }

/// The same two values in the other order.
fn swap[A, B](pair: Pair[A, B]) -> Pair[B, A] {
  Pair{first: pair.second, second: pair.first}
}

fn main() {
  let pair = Pair{first: 1, second: "one"}
  print("swap({pair}) = {swap(pair)}")
}
```

```output
swap(Pair{first: 1, second: "one"}) = Pair{first: "one", second: 1}
```

## Tuples

A tuple groups values of different types without naming them: `(1, "one")`. A member is read by its position, `pair[0]`. `()` is the empty tuple, the unit value.

## Collections

| Type | Built with | Notes |
| --- | --- | --- |
| `Array[T]` | `[1, 2, 3]` | an ordered sequence; `push`, `insert`, and `remove` return a new array |
| `Map[K, V]` | `mapOf([("a", 1)])` | keys kept in order |
| `Set[T]` | `#{1, 2, 3}` or `setOf([1, 2, 3])` | members kept in order |

Arrays, maps, and sets never change in place: every operation answers a new value that shares what it can with the old one. Arrays carry built-in methods such as `length()`, `contains(x)`, `map(f)`, `filter(f)`, and `reduce(f, initial)`. Maps carry `get(key)`, `containsKey(key)`, `insert(key, value)`, `remove(key)`, `keys()`, and `size()`. `value in set` tests membership.

```pudu
module Collections

fn main() {
  let squares = [1, 4, 9, 16]
  let born = mapOf([("Ada", 1815), ("Grace", 1906)])
  let primes = #{2, 3, 5, 7}

  print("squares         = {squares}")
  print("born[\"Ada\"]     = {born.get("Ada")}")
  print("born + Alan     = {born.insert("Alan", 1912).size()} entries")
  print("5 in primes     = {5 in primes}")
}
```

```output
squares         = [1, 4, 9, 16]
born["Ada"]     = Some(1815)
born + Alan     = 3 entries
5 in primes     = true
```
