---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Reminders.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, reminders, unstable]
aliases: [Std Mobile Reminders]
---

# Std Mobile Reminders

## Purpose and interface

Device reminders. Marked `@unstable("mobile")`.

- `type Item = { id, title, notes, completed, dueEpoch }`.
- `query(reported, includeCompleted) -> Bytes`: answered by `View.RemindersList`.
- `add(reported, title, notes, dueEpochSec) -> Bytes`: a due time of zero means no due date.
- `setCompleted(reported, reminderId, completed) -> Bytes`.
- `parseList(payload) -> Array[Item]`: reads `id`, `title`, `notes`, a completed flag written as `1`,
  and the due epoch.

Add and set-completed are answered by `View.Completed`.

## Grill Log

- **Q:** Why is the completed flag compared to the text `1`?
  **A:** The native side writes the flag as a digit in the tab separated reply, so any other text reads
  as not completed.
- **Q:** Why does a missing due field default to `0`?
  **A:** Zero is the wire value for no due date, so an absent field means the same as an explicit zero.

## Referenced by

Std Mobile
