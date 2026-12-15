---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Calendar.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, calendar, unstable]
aliases: [Std Mobile Calendar]
---

# Std Mobile Calendar

## Purpose and interface

Calendar event queries and deletion on a mobile device. Marked `@unstable("mobile")`.

- `type EventItem = { id, title, startEpoch, endEpoch, location }`, all text.
- `query(reported, startEpochSec, endEpochSec) -> Bytes`: a request for events overlapping the range,
  answered by a `View.CalendarEvents` message.
- `delete(reported, eventId) -> Bytes`: answered by `View.Completed`.
- `parseEvents(payload) -> Array[EventItem]`: reads the newline and tab separated reply.

## Grill Log

- **Q:** Why are the epochs carried as text in `EventItem`?
  **A:** The reply is a tab-separated text payload, and the fields are passed through unparsed, so the
  caller converts them only where a number is needed.
- **Q:** Why does a missing column become an empty string rather than a failure?
  **A:** A row with fewer fields than expected still yields an item, so one short row does not drop the
  whole reply.

## Referenced by

Std Mobile
