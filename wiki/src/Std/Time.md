---
type: module
path: "@root/lib/Std/Time.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, time]
aliases: [Std Time]
---
# Std Time
## Purpose
Represent instants, durations, dates, and times of day over runtime clock/calendar effects.
## Interface
Exports value types, arithmetic/comparison, formatting/parsing including RFC3339, UTC conversion, local offset, duration description, and elapsed time.
## Governance and algorithm
Calendar and formatting host failures remain `Result`; conversions compose the runtime fields with `?` and preserve millisecond units explicitly.
A field read from text answers its fallback when its digits spell more than an `Int` holds, checked before each multiplication.
`fromRfc3339` reads the interchange form through [[Std Time Format]]: a fraction of a second and an offset are accepted, the offset is applied, and digits past the millisecond are dropped. Text with a space before or after the timestamp is refused, where it was accepted before; one space may stand in place of the `T`; `-00:00` reads as offset zero; `:60` seconds is accepted as the instant that follows the minute.
`toRfc3339` writes whole seconds; `toRfc3339Millis(value: &Instant) -> Str` always writes three digits of milliseconds.
## Grill Log
- **Q:** Why keep `Instant` and `Duration` distinct when both hold milliseconds? **A:** One is a point and one an amount; mixing them silently would make invalid arithmetic readable. _Rejected:_ one numeric alias.
- **Q:** Take whole seconds by integer division? **A:** No. _Rationale:_ division rounds toward
  zero, so an instant before the epoch named the second after it, against the documented promise
  (#419). A negative remainder steps back one.
- **Q:** Why does `toRfc3339` not write a fraction when there is one? **A:** Texts with and without a fraction do not sort as time, and that order is promised; one function always writes none, the other always writes three digits.
- **Q:** Trim the text first? **A:** No, a caller that reads a padded field trims it; the reader accepts the format and nothing around it.
`monotonicNanos()` exposes `clockNanos` (#670): only differences are meaningful.

## Referenced by
[[src/Std/_MOC]] · [[architecture/STDLIB]]
