---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduChrome.java"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, native, android, theme, toolbar, dialog]
aliases: [PuduChrome, Native Android Chrome]
---

# PuduChrome

## Purpose and interface

The colors of the views the host adds around the program's nodes: the toolbar title and up arrow, the tab labels, and the sheet's ground. These views are not nodes, so the node painter never reaches them. Main thread only.

```java
final class PuduChrome
static void colors(int surface, int ink)
static boolean lightGround()
static void bar(Toolbar bar)
static void label(Button label)
static void sheet(Dialog sheet)
```

## Behavior

- `colors` records the Surface and Ink colors of the appearance in effect.
- `lightGround` reports whether the recorded Surface is light: its luminance is above 0.5. [[PuduSystem]] reads it to choose dark status bar text under the automatic style.
- `bar` sets the toolbar's title color and tints the up arrow, when there is one, with Ink. The arrow is mutated first so the theme's shared drawable keeps its color.
- `label` sets a tab label's text color to Ink.
- `sheet` tints the dialog window's background with Surface. This keeps the platform's shape and inset.

## Invariants

- The text of the host's own views and the ground under it always come from the same appearance.
- The class depends on no other Pudu class, so the navigator and the tabs can both use it without a cycle.

## Negative Logic

- No repaint from here. [[PuduBridge]] asks the navigator and the tabs to repaint.
- No color of its own. Both values come from the role table of the host.

## Dependencies and consumers

Depends on the platform `android.widget.Toolbar`, `android.widget.Button` and `android.app.Dialog`. Consumers: [[PuduBridge]], [[PuduNavigator]], [[PuduTabs]], [[PuduSystem]].

## Resolved Grill Log

- **Q:** Why not a night-aware theme in the manifest? **A:** The program can fix an appearance and its own tones, which a manifest theme cannot follow.
- **Q:** Why tint the sheet's background rather than replace it? **A:** Replacing it drops the platform's rounded shape and inset.
- **Q:** Why a separate class? **A:** The navigator and the tabs need the same three rules and neither should own the other's.

## Referenced by

[[PuduBridge]] · [[PuduNavigator]] · [[PuduTabs]] · [[PuduSystem]]
