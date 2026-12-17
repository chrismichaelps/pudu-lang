# Generics

Generic code is written once and used with many types. `Array[T]`, `Option[T]`, and `Result[T, E]` are generic, and your own functions and types can be too. This chapter builds on [functions](/docs/functions) and [traits](/docs/traits).

## Type parameters

A type parameter is a name for a type the caller chooses. It is written in square brackets after the function's or the type's name, and the compiler works out what it stands for at every use:

```pudu
module Stacks

/// A last-in, first-out sequence of values of one type.
type Stack[T] = { items: Array[T] }

/// A stack holding nothing.
fn empty[T]() -> Stack[T] = Stack{items: []}

/// The stack with one more item on top.
fn push[T](stack: Stack[T], item: T) -> Stack[T] = Stack{items: stack.items.push(item)}

/// The top item, if the stack holds any.
fn peek[T](stack: &Stack[T]) -> Option[T] {
  if stack.items.isEmpty() { None } else { Some(stack.items[stack.items.length() - 1]) }
}

fn main() {
  let numbers: Stack[Int] = push(push(empty(), 1), 2)
  let words = push(empty(), "top")
  let nothing: Stack[Bool] = empty()
  print("peek(numbers) = {peek(&numbers)}")
  print("peek(words)   = {peek(&words)}")
  print("peek(nothing) = {peek(&nothing)}")
}
```

```output
peek(numbers) = Some(2)
peek(words)   = Some("top")
peek(nothing) = None
```

`Stack[Int]` and `Stack[Str]` are different types. A function that takes a `Stack[Int]` does not accept a `Stack[Str]`, and nothing is checked at run time to make that true.

## Several parameters

A declaration can take as many type parameters as it needs:

```pudu
module Entries

/// A key paired with the value filed under it.
type Entry[K, V] = { key: K, value: V }

/// The entry read the other way round.
fn inverse[K, V](entry: Entry[K, V]) -> Entry[V, K] = Entry{key: entry.value, value: entry.key}

fn main() {
  let born = Entry{key: "Ada", value: 1815}
  print("inverse({born}) = {inverse(born)}")
}
```

```output
inverse(Entry{key: "Ada", value: 1815}) = Entry{key: 1815, value: "Ada"}
```

## Bounds

A plain type parameter promises nothing about its type, so the function can only move values of it around. A bound asks for a trait, and then the function may use what the trait provides:

```pudu
module Ranking

import Std.List as List

/// Something with a score that orders it against its peers.
trait Scored {
  fn score(self: &Self) -> Int
}

type Player = { name: Str, points: Int }

/// A team scores three points for each win.
type Team = { name: Str, wins: Int }

impl Scored for Player {
  fn score(self: &Self) -> Int { self.points }
}

impl Scored for Team {
  fn score(self: &Self) -> Int { self.wins * 3 }
}

/// The highest-scoring entrant, if there are any.
fn best[T: Scored](entrants: &Array[T]) -> Option[T] {
  List.maximumOn(entrants, |entrant| entrant.score())
}

fn main() {
  let players = [Player{name: "Ada", points: 12}, Player{name: "Grace", points: 30}]
  let teams = [Team{name: "Red", wins: 4}, Team{name: "Blue", wins: 7}]
  print("best(players) = {best(&players)}")
  print("best(teams)   = {best(&teams)}")
}
```

```output
best(players) = Some(Player{name: "Grace", points: 30})
best(teams)   = Some(Team{name: "Blue", wins: 7})
```

The bound is checked where `best` is called: calling it with an array of a type that does not implement `Scored` is a compile error at that call, naming the missing implementation.

## Traits generic code asks for

A few traits appear in almost every generic signature. Three are part of the language and need no import; the comparison traits live in [Std.Order](/module/Std.Order) and are imported like anything else:

| Trait | A type that has it can | Comes from |
| --- | --- | --- |
| `Copy` | be copied rather than moved; numbers, `Bool`, and `Char` are | the language |
| `Send` | be handed to another worker | the language |
| `Sync` | be shared between workers | the language |
| `Eq` | be compared for equality | `import Std.Order {Eq}` |
| `Ord` | be ordered and sorted | `import Std.Order {Ord}` |
| `Hash` | be a key in a hash map | `import Std.Order {Hash}` |

`List.sorted` is declared with `where T: Ord`, so it sorts numbers and text but refuses a record that has no ordering.

## where clauses

When bounds get long, they can move after the signature:

```pudu
module Medians

import Std.List as List
import Std.Order {Ord}

/// The middle element once sorted: the median of an odd-length sequence.
fn median[T](items: &Array[T]) -> Option[T] where T: Ord {
  let ordered = List.sorted(items)
  if ordered.isEmpty() { None } else { Some(ordered[ordered.length() / 2]) }
}

fn main() {
  print("median([9, 1, 5])       = {median(&[9, 1, 5])}")
  print("median([\"b\", \"c\", \"a\"]) = {median(&["b", "c", "a"])}")
}
```

```output
median([9, 1, 5])       = Some(5)
median(["b", "c", "a"]) = Some("b")
```

## Parameters that stand for a container

A type parameter usually stands for a type, like `Int` or `Str`. A parameter written `F[_]` stands for a type that still takes one argument — `Array`, `Option`, or a generic type of the program's own — so one trait can describe every container that can be transformed without changing its shape:

```pudu
module Containers

/// A shape of container whose elements can each be transformed.
trait Container[F[_]] {
  fn transformed[A, B](self: &F[A], change: fn(A) -> B) -> F[B]
}

/// Exactly two values of one type.
type Pair[T] = { left: T, right: T }

impl Container[Pair] for Pair {
  fn transformed[A, B](self: &Pair[A], change: fn(A) -> B) -> Pair[B] {
    Pair{left: change(self.left), right: change(self.right)}
  }
}

impl Container[Array] for Array {
  fn transformed[A, B](self: &Array[A], change: fn(A) -> B) -> Array[B] {
    self.map(change)
  }
}

/// The length of every text in any container, keeping the container's shape.
fn lengths[F[_]](texts: &F[Str]) -> F[Int] where F: Container {
  texts.transformed(|text: Str| text.length())
}

fn main() {
  print("lengths(Pair)  = {lengths(&Pair{left: "pudu", right: "huemul"})}")
  print("lengths(Array) = {lengths(&["forest", "fern", "moss"])}")
}
```

```output
lengths(Pair)  = Pair{left: 4, right: 6}
lengths(Array) = [6, 4, 4]
```

`F[_]` declares that `F` takes exactly one argument; `F[_, _]` would take two. An implementation names the bare constructor, `impl Container[Pair] for Pair`, and `lengths` then works for anything that implements `Container`, keeping the caller's container: a `Pair` in, a `Pair` out. [Std.Mappable](/module/Std.Mappable) is the standard library's trait of this kind.

## Type aliases

An alias gives a type a shorter or more meaningful name. It stands for exactly the type it names, and it can take parameters of its own:

```pudu
module Aliases

/// Marks by student.
type Marks = Map[Str, Int]

/// Values that each carry a label.
type Labelled[T] = Array[(Str, T)]

/// The sum of every mark.
fn total(marks: &Marks) -> Int {
  var sum = 0
  for (_, points) in *marks {
    sum = sum + points
  }
  sum
}

/// The labels, in order.
fn labels[T](items: &Labelled[T]) -> Array[Str] {
  items.map(|pair: (Str, T)| pair[0])
}

fn main() {
  let marks: Marks = mapOf([("Ada", 3), ("Grace", 4)])
  let tasks: Labelled[Bool] = [("done", true), ("open", false)]
  print("total(marks)  = {total(&marks)}")
  print("labels(tasks) = {labels(&tasks)}")
}
```

```output
total(marks)  = 7
labels(tasks) = ["done", "open"]
```

## Generic code is checked once

A generic function's body is checked against its bounds, not against each type it is later used with. A body that calls `score()` on a `T` without the `Scored` bound is refused where the function is written, before anything calls it. Instantiating a generic function never produces an error inside its body.
