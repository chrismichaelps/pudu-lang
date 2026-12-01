---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduAccess.java"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, native, android, accessibility]
aliases: [PuduAccess]
---

# PuduAccess

## Purpose and interface

`PuduAccess` gives a view the accessibility its name alone does not carry: the
traits of `Std.Mobile.Access`, a hint, a value, and the named custom actions a
screen reader offers. It is an `android.view.View.AccessibilityDelegate` attached to
the view through its tag, so one delegate serves the view's whole node info. The
platform bridge reaches it through the `traits`, `accessHint`, `accessValue` and
`actions` entry points, which the Android host calls from the handlers in
[[pudu-android-capabilities]].

```java
final class PuduAccess extends View.AccessibilityDelegate
static PuduAccess of(View view)
static final int FIRST_ACTION = 0x7f0f1000, ACTED = 75;
```

The trait bits follow the iOS order used by `Std.Mobile.Access`: BUTTON (bit 0),
LINK (1), HEADER (2), SEARCH (3), IMAGE (4), SELECTED (5), KEY (7), STATIC_TEXT (8),
NOT_ENABLED (10), UPDATES (11), ADJUSTABLE (13), PAGE_TURN (15), TAB_BAR (16) and
TOGGLE (17). The host refuses a mask of 2^19 or more before it reaches this class.

## Algorithm and invariants

- `traits` stores the mask and maps it to platform state: a heading on API 28 or
  later, the selected flag, a polite live region when UPDATES is set, and a
  screen-reader-focusable view on API 28 or later.
- `hint` stores the text and sets it as the tooltip on API 26 or later. `value`
  stores the text and sets it as the state description on API 30 or later.
- Role mapping, first match wins: BUTTON or KEY gives `android.widget.Button`, TOGGLE
  gives `android.widget.ToggleButton`, SEARCH gives `android.widget.EditText`, IMAGE
  gives `android.widget.ImageView`, ADJUSTABLE gives `android.widget.SeekBar`,
  TAB_BAR gives `android.widget.TabWidget`, and STATIC_TEXT gives
  `android.widget.TextView`. A mask with none of these keeps the view's own class.
- `onInitializeAccessibilityNodeInfo` applies the role, the hint on API 26 or later,
  disabled for NOT_ENABLED, clickable for BUTTON or LINK, selected for SELECTED,
  scroll forward and backward for ADJUSTABLE, and page down for PAGE_TURN. Traits with
  no platform form are kept in the mask for the report and otherwise ignored.
- Named actions: `actions` stores the action tag and the names. Each name becomes an
  `AccessibilityAction` whose id is `FIRST_ACTION + index`.
- `performAccessibilityAction` maps an id back to its index. When the index is inside
  the names, it reports `ACTED` (75) through `PuduBridge.event` with the action tag
  and the index, and returns true. Any other id goes to the superclass.
- The mask and the action list are replaced whole on each update, so the node info
  always reflects the last description the program sent.

## Negative Logic

- No trait is turned into a behavior the platform does not have. A trait with no
  form on Android is recorded in the mask and produces no node info change.
- The delegate does not report focus or live-region changes itself beyond the
  live-region setting that `traits` applies.
- Actions are not invoked from here. The program receives ACTED and decides what the
  action does.

## Dependencies and consumers

[[Native Android Activity]] (the host activity that owns the view tree),
[[pudu-android-capabilities]] (the handlers that call the entry points above),
[[pudu-ios-access]] (the iOS counterpart that reads the same trait order).

## Resolved Grill Log

- **Q:** Why do custom action ids start at `0x7f0f1000` rather than at zero?
  **A:** The platform's own actions use small ids. Starting past every platform id
  keeps a named action's id from matching a standard action. _Rejected:_ numbering the named
  actions from zero.
- **Q:** Why do traits and named actions share one delegate?
  **A:** The platform builds one node info per view. Two delegates would each write
  part of it, and the later one would overwrite the other's role or actions. One
  delegate on the view keeps traits and actions in the same node info. _Rejected:_ a
  separate delegate per capability.

## Referenced by

[[pudu-android-capabilities]] · [[Native Android Activity]] · [[src/Pudu/Backend/_MOC]]
