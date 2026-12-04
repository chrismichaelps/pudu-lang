---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduListener.java"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, android, native, java]
aliases: [PuduListener]
---

# PuduListener

## Purpose and interface

Java listener staged beside [[PuduBridge]] that owns one listener per platform control. It reports the person's change as the event kind the host chose for that control, carrying the control's current tag. Each listener implements the click, text watcher, checked-change, seek-bar, number-picker, radio-group and editor-action interfaces, and [[PuduBridge]] attaches the one that matches the control.

Kinds reported:

- `TAPPED` (1): a click on a control that is not a value control.
- `CHANGED` (3): each text change of a text control, with the field's text.
- `SWITCHED_ON` (4) and `SWITCHED_OFF` (5): a checked-change of a switch or check box.
- `VALUED` (21): a slider step, a stepper value, or a segment chosen, with the value or index in the detail word.
- `SUBMITTED` (77): the return key of a text control, with the field's text (#1108).

`attach(view, kind)` stores the listener under a resource key on the view and installs it. `steps(low, step)` sets the mapping from a slider or stepper index to its value.

## Invariants

- Each control has at most one listener, stored under `R_LISTENER` on the view, and `of(view)` returns it.
- A text control attaches the text watcher and the editor-action listener only when its kind is `CHANGED`.
- A slider reports only when the stepped value changes, so a drag reports once per step.
- A segment's id is its index plus one, so a segment reports `id - 1`, and an id of zero reports nothing.
- `SUBMITTED` is reported once per return key: an IME action, or a hardware Enter on key down.

## Negative Logic

- The editor-action listener never consumes the action. It returns `false`, so the platform still handles it.
- A value the host sets while [[PuduBridge]] `quiet` is set is never reported, so a program's own update does not echo back as an event.
- The listener does not reset or dismiss the keyboard itself.

## Dependencies

Depends on [[PuduBridge]], which owns the `quiet` flag, the tag lookup `tagOf`, and the event sink `event`. The kinds mirror the event codes of [[Std Mobile Events]].

## Resolved Grill Log

- **Q:** Consume the editor action after reporting? **A:** No. Returning `false` keeps `Done` closing the keyboard and `Next` moving focus as the platform does. _Rejected:_ returning `true` and re-implementing keyboard dismissal.

## Referenced by

[[PuduBridge]] · [[pudu-android-host]]
