---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Json/Escape.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.2
depth_status: SHALLOW
coupling: 0.0
interface_stability: 0.9
tags: [module, shallow, json]
aliases: [Json Escape]
---

# Json Escape

## Purpose

Escape text for use inside a JSON string literal. This is the lowest JSON layer: both the
documentation encoder ([[Doc Json]]) and the lifecycle encoder ([[Lifecycle Json]]) need it, and it
depends on nothing else in the project.

## Interface

```haskell
escapeJson :: Text -> Text
```

The result has no surrounding quotes. Callers add them: `jsonText` in [[Lifecycle Json]] and the
quoting helper in [[Doc Json]].

## Invariants

- The quote and the backslash are escaped with a backslash. Newline, carriage return and tab become
  `\n`, `\r` and `\t`.
- Any other scalar below U+0020 is escaped numerically as `\u` followed by four lowercase hex digits.
  U+0000 therefore becomes `\u0000`.
- Every other scalar passes through unchanged, so non-ASCII text stays as UTF-8.
- The escaper is a total function over `Text`. It never fails and never drops a scalar.

## Negative Logic (Prohibited Paths)

- Does not drop control scalars. A reader wrote the source being indexed, and silent loss would make
  the output disagree with the file it describes.
- Does not escape `/` or markup characters. Escaping for an HTML script element is a separate
  boundary, owned by [[Doc Site]].
- Does not add quotes and does not validate its input.

## Algorithm

One pass over the scalars with `Text.concatMap`. Each scalar maps to its escape, and the hex digits
of a control scalar are produced by a small base-16 loop.

## Edge Cases

- An empty text returns the empty text.
- A control scalar whose code is a single hex digit is padded to four digits.

## Depth

SHALLOW: one mapping over scalars. The module exists so the layering is explicit.

## Grill Log

- **Q:** Why move the escaper out of [[Doc Json]]? **A:** The lifecycle encoder needs the escaper, and
  [[Doc Json]] needs the lifecycle encoder to emit the `lifecycle` object. If the escaper stayed in
  `Doc.Json`, the two modules would import each other. The escaper is the lowest layer both need, so
  it sits below both. _Rejected:_ a copy of the escaper in [[Lifecycle Json]]; moving lifecycle
  encoding into `Doc.Json`, which would make the API index depend on the documentation encoder.
- **Q:** Did existing importers change? **A:** No. [[Doc Json]] still exports `escapeJson`, so the
  documentation spec and [[Cli Api]] import it from the same place as before.

## Referenced by

[[src/Pudu/_MOC]] · [[Doc Json]] · [[Lifecycle Json]] · [[Cli Api]]
