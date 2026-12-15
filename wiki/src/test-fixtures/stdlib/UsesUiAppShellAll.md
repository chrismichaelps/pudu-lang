---
type: module
path: "@root/test-fixtures/stdlib/UsesUiAppShellAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, ui, preferences, menu, navigation]
aliases: [Uses Ui App Shell All]
---

# Uses Ui App Shell All

## Purpose and interface

Executable fixture for the application shell: [[Std Ui]] preferences, menus, keymap, navigation, and
screen focus. Its `main` returns `preferences() * 10000 + menus() * 100 + trapping()`, so each group
reports its own held assertion count in its own decimal range.

The preferences group sets typed values with fallbacks for absent or mistyped keys, saves and loads a
file in a nested directory, reads an absent file as empty, refuses a file whose root is not an object,
and refuses an application name that would escape its directory. Writes to the real settings location
happen only when `PUDU_PREFERENCES_SAVE` is `1`. The menus group checks command listing, the problem
report for an empty menu, a duplicated command, and a shortcut to an unoffered command, open and close
transitions, and the drawn menu with shortcuts read aloud. The trapping group checks that a shown
confirmation dialog limits focus to its own controls and wraps focus inside them.

## Grill Log

- **Q:** Why does the preferences group use a fresh scratch directory? **A:** Runs at the same time
  never meet on one settings file. The scratch tree is removed at the end of the group.
- **Q:** Why is the real settings file written only under an environment flag? **A:** A default run
  must not touch the person's own preferences. The write is opt-in through `PUDU_PREFERENCES_SAVE`.

## Referenced by

[[Std Ui]] · [[Std Ui Menu]] · [[Std Ui Navigation]]
