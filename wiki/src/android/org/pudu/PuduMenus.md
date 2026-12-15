---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduMenus.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, dialog, menu]
aliases: [Android Menus]
---

# Android Menus

## Purpose and interface

Alerts, action sheets and context menus for a Pudu app on Android.

- `alert(tag, style, heading, message, roles, labels)` builds a centered alert. Up to three choices
  show as its buttons.
- A choice reports `CHOSE` (10) with the alert's tag and the choice's index.
- `attach(view, tag, roles, labels)` shows a context menu on a long press. A menu item reports
  `PICKED` (13) with the menu's tag and the item's index.
- `choose(index)` and `pick(view, index)` take a choice or item as a person would. A self-test uses
  them to drive the shown dialog.

Roles follow the feedback vocabulary of the standard library: 0 is plain, 1 is cancel and 2 is
destructive. A destructive menu item is labelled as such.

## Grill Log

- **Q:** Why are roles numbers and not names? **A:** The numbers match the standard library's
  feedback type, so the same role value crosses the bridge unchanged.
- **Q:** Why keep the shown alert's choice handlers in static fields? **A:** The self-test takes a
  choice from the dialog that is on screen, and it can only reach handlers that are still held.

## Referenced by

[[Android Host]]
