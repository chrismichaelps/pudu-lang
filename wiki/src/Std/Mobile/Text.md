---
type: module
path: "@root/lib/Std/Mobile/Text.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, native, ui]
aliases: [Std Mobile Text]
---

# Std Mobile Text

## Purpose and interface

Pure value of label text flow: how many lines a label shows, where its ellipsis falls, how strictly it breaks lines and which break opportunities it takes. It encodes the choice as one TEXT_FLOW instruction of [[Std Mobile Stream]], and the host applies the words to the label's platform view. The module performs no I/O.

Exports:
- `type Cut = Clipped | Start | Middle | End`: ellipsis positions, wire codes 0 to 3 in that order. `Clipped` shows none.
- `type Strictness = Automatic | Loose | Normal | Strict`: line-breaking strictness, wire codes 0 to 3 in that order.
- `type Breaks = Characters | Phrases`: break opportunities, wire codes 0 and 1 in that order.
- `type Flow = { lines: UInt32, cut: Cut, strictness: Strictness, breaks: Breaks }`: `lines` is the most lines shown, `0` for no limit.
- `BODY`: every line shown, no ellipsis, the platform's own line breaking.
- `SINGLE`: one line ending in an ellipsis.
- `HEADING`: at most two lines ending in an ellipsis, strict breaking and breaks between phrases.
- `limited(lines)`: `BODY` with the given line limit and an `End` ellipsis.
- `cutCode`, `strictnessCode` and `breaksCode`: the wire code of one kind.
- `flow(out, node, chosen)`: writes the TEXT_FLOW instruction for the label node.

## Invariants

- The module is pure and performs no I/O.
- Wire codes come from the const Map tables `CUTS`, `STRICTNESSES` and `BREAKS`, keyed by the kind and holding the codes. A kind is looked up in a table, never through an if-ladder or a match. Each table has an entry for every kind, so the fallback of `coded` is never taken.
- `lines` counts lines, and `0` means no limit.
- On iOS, `Automatic`, `Normal` and `Strict` all select the platform's standard line-break strategy. `Loose` turns the strategies off. `Phrases` selects the Hangul word-priority strategy.
- On Android, `Strictness` and `Breaks` reach the platform from API 33 only. Older releases keep their own breaking.

## Negative Logic

- The module never measures text or counts the lines a label wraps to. The platform does that.
- No per-language strictness setting exists. iOS has none, and Android's setting is the same for every language.
- `Start` and `Middle` are meant for a label of one line. The module does not refuse them on a label of more lines.
- No selection, attributed text or per-run styling.
- No I/O and no platform call.

## Dependencies and consumers

Depends on [[Std Mobile Stream]] for the TEXT_FLOW writer. Consumers: [[Std Mobile View]], which applies a flow through `Flowing`, and [[Std Mobile App]], whose `flowing` builds one.

## Resolved Grill Log

- **Q:** A wrapper or new `Label` fields? **A:** A `Flowing(Flow, View)` wrapper that adds no node, like `Typed`, so `Label` keeps its shape and the diff re-emits the flow only when it changes. _Rejected:_ four more fields on every label.
- **Q:** One instruction or one per option? **A:** One. An ellipsis without a line limit has no meaning, so the limit, the ellipsis, the strictness and the breaks travel together in one TEXT_FLOW. _Rejected:_ a separate instruction per option, which could arrive without the others.
- **Q:** What does iOS do with strictness? **A:** iOS has no per-language setting. `Loose` turns the platform's line-break strategies off and the other values keep them. Phrase breaks keep Korean words whole. Android applies strictness and phrase breaks from release 13 (API 33) and keeps its own breaking before that.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile Stream]] · [[Std Mobile View]] · [[Std Mobile App]] · [[UsesMobileText Fixture]]
