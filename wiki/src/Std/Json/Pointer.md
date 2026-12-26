---
type: module
path: "@root/lib/Std/Json/Pointer.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, json, json-pointer, rfc6901]
aliases: [Std Json Pointer]
---

# Std Json Pointer

## Purpose

Address one value inside a JSON document with the text form of RFC 6901, and read, add, remove or
replace it. An address such as `/users/0/name` is one step for each key or list position on the way
down. The empty address is the whole document. Every key has an address, because `~1` stands for a
slash and `~0` for a tilde inside a step.

## Interface

12 exports: the `Problem` type, `parse`, `render`, `read` and `readAt`, `add` and `addAt`, `remove`
and `removeAt`, `replace` and `replaceAt`, and `explain`.

### Types

- `Problem = Malformed(Str) | Missing(Str)`: why an address was refused. `Malformed` means the text is
  not an address. `Missing` means it is well formed and names nothing in the document, and holds the
  address up to and including the step that found nothing.

### Operations

- `parse(address: Str) -> Result[Array[Str], Problem]`: the steps of an address, each as the key it
  stands for.
- `render(steps: &Array[Str]) -> Str`: the address that `parse` reads back as these steps.
- `read(document: &Json, address: Str) -> Result[Json, Problem]` and `readAt`: the value at an
  address, the second taking steps already apart.
- `add`, `addAt`: the document with a value added at an address. In an object the key is added or its
  value replaced. In a list the value is put before the item at that position, and the position after
  the last item or the step `-` puts it at the end.
- `remove`, `removeAt`: the document without the value at an address. Items after a removed list item
  move up.
- `replace`, `replaceAt`: the document with the value at an address replaced. There must be one.
- `explain(problem: &Problem) -> Str`: the problem in words for a person.

Every operation answers a new document and leaves the one given as it was.

## Governance

- **Refusals are exact.** A step that is not a non-negative position is refused. A leading zero is
  refused, as is `-` when reading, because `-` names a place after the last item and not an item.
  A position past the end of a list is `Missing`.
- **Escapes are checked.** Every tilde must be followed by `0` or `1`, and that check runs on each
  tilde in turn, so `/~~01` is `Malformed`: the first tilde is followed by another tilde, not by an
  escape. A malformed address is refused whole, so no address is silently reinterpreted.
- **The whole document cannot be removed.** `remove` with the empty address answers
  `Missing("")`.
- **Addresses round trip.** Every address that `parse` accepts is written back identically by
  `render`, which the fixture checks on each address it reads.

### Linkage

- **Requires:** [[Std Json]] for the `Json` value.
- **Consumed by:** [[Std Json Patch]], which applies each operation of a patch through these
  functions.

## Algorithm

`parse` splits the text on slashes after checking each written step for valid escapes, then unescapes
`~1` before `~0`, so a written `~01` reads as the two characters `~1`. `render` escapes in the
opposite order. `readAt` walks the steps and asks each holder for its child. `addAt`, `removeAt` and
`replaceAt` share one walker, `edited`, which descends to the holder named by the last step, applies
the change there, and rebuilds every holder above it around the result. A failure at any depth
reports the address of that depth, so the `Missing` text names exactly where the walk stopped.

## Negative Logic (Prohibited Paths)

- No step is read as a position when it has a sign, a leading zero, or any character other than a
  digit.
- No escape is guessed: an invalid escape is refused, never passed through.
- No change is made in place; a failing step produces no partial document.

## Edge Cases

- The empty address reads the whole document, and `add` at the empty address answers the value given.
- A list position equal to the list length is valid for `add` and not for `read`.
- A key containing a slash, a tilde, or a space is addressed with its escape and found.
- A number too large for an `Int` step is `Missing`, not a crash.

## Depth

Twelve exports over one walker. Every write goes through `edited`, so the rules for missing steps
hold for `add`, `remove` and `replace` alike.

## Grill Log

- **Q:** Why does `remove` refuse the empty address? **A:** Removing the whole document leaves no
  value to hold the result, and a patch that did so would have no meaningful document to continue
  from. _Rejected:_ answering `null`, which would store a value the caller did not ask for.
- **Q:** Why is `-` refused by `read`? **A:** It names the place after the last item, which exists
  only for writing. Reading it has no value to answer, so the refusal reports `Missing` at that step.
- **Q:** Why are leading zeros refused? **A:** RFC 6901 does not allow them, and accepting `01` as
  `1` would make two addresses name one value and break the round trip.
- **Q:** Why are unescaped tildes refused instead of passed through? **A:** A tilde that is not part
  of an escape has no meaning in the standard, so keeping it would give a key the caller did not
  write.

## Referenced by

[[Std Json Patch]] · [[Std Json]] · [[src/Std/_MOC]] · [[architecture/STDLIB]] ·
[[Uses Json Pointer All]]
