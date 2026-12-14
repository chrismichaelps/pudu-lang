---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduBridge.java"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, native, android, bridge, jni]
aliases: [PuduBridge, Native Android Bridge]
---

# PuduBridge

## Purpose and interface

The Java side of the JNI bridge of the Android host. The C host calls its static methods by name; each method forwards to the class that owns the work: [[PuduSystem]] for system requests, [[PuduNavigator]] for the page stack, [[PuduTabs]] for the tab bar, [[PuduFetch]] for requests, and the other classes of this folder. The bridge holds no state. Platform work runs on the main thread.

```java
final class PuduBridge
static void navigate(int[] ids, View[] bodies, boolean[] fills, String[] titles, int sheetStyle, int sheet, View sheetBody, boolean sheetFills)
static void tabs(..., int selected, int sheetStyle, int sheet, View sheetBody, boolean sheetFills)
static void follow(int tag, String url)
static void keep(String text)
static void immersive(Activity activity, boolean on)
static void textFlow(TextView label, int lines, int cut, int strictness, int breaks)
static void scrollCover(View view, float height)
```

`follow` takes no Activity parameter.

## Behavior

- `root(null, ...)` removes the surface's views and closes the tabs and the navigator; a RESET reaches it through `pudu_do_reset` of [[pudu-android-host]], so the host returns to its starting screen.
- `navigate` and `tabs` take the sheet style code of [[Std Mobile Navigation]]: 0 none, 1 page sheet, 2 full screen, 3 form sheet, 4 half sheet. The code replaces the former boolean, so the JNI argument changes from `Z` to `I`. The code is passed unchanged to the navigator or the tab bar, which size the dialog through `PuduNavigator.styled`.
- `surface(int color, int accent, int ink)` records the three colors in [[PuduChrome]] then calls `PuduSystem.restyle()` to set the status bar text, and repaints the navigator and the tabs, so the host's own views and the status bar follow the ground the nodes are painted on.
- An animated `scrollTo` on a list uses `smoothScrollToPositionFromTop(index, 0)`, so the row ends at the top of the list, as on iOS, instead of merely being visible (#1193).
- `scrollCover(view, height)` sets the view's top padding to the cover in pixels and turns clip-to-padding off, so content scrolls beneath the header and a row starts below it. Its height is in points and is converted with the display density (#1193).
- `textFlow` forwards its four codes to `PuduEssentials.textFlow` (#1193).
- `follow(int tag, String url)` forwards to `PuduSystem.follow`, which starts the URL only in an installed application that claims it and sends OPENED with the tag. A URL with no scheme or no claiming application is answered false by [[PuduSystem]]. It is called from `pudu_do_follow` of [[pudu-android-routes]].

## Invariants

- Every answer carries the tag the C host passed in.
- Platform calls are made only on the main thread.

## Negative Logic

- No checking or refusal here. The C side in [[pudu-android-routes]] refuses a malformed NAVIGATE or TABS, and a style code above 4, before it calls in.
- No browser fallback for FOLLOW. The bridge reaches the non-browser path only.
- No decisions are taken here; the bridge only forwards.

## Dependencies and consumers

Called by [[pudu-android-host]], [[pudu-android-routes]], [[pudu-android-services]] and [[pudu-android-capabilities]]. Forwards to [[PuduSystem]], [[PuduNavigator]], [[PuduTabs]], [[PuduFetch]], [[PuduActivity]] and the service classes. Program side: [[Std Mobile Stream]], [[Std Mobile System]].

## Resolved Grill Log

- **Q:** Why does the bridge pass a style code and not a dialog? **A:** The bridge stays a thin JNI surface. The style's geometry belongs to the navigator, so one `styled` method serves the stack and the tabs.
- **Q:** Why does the bridge not check the URL? **A:** The check belongs with the platform lookup in [[PuduSystem]], which knows whether an application claims the URL. A check here would duplicate that lookup.

## State restoration (#1098)

- `keep(String text)` stores the kept text in `PuduSystem.kept`. It is called from `pudu_do_keep` of [[pudu-android-routes]]. It reports nothing.

## #1108 — text input

`inputMode` forwards the correction flag and the limit to [[PuduEssentials]].
## Immersive mode (#1102)

- `immersive(boolean on)` forwards to `PuduSystem.immersive`, which hides or shows the system bars. It is called from `pudu_do_immersive` of [[pudu-android-routes]]. It reports nothing.

## Referenced by

[[src/_MOC]] · [[PuduNavigator]] · [[PuduTabs]] · [[PuduSystem]] · [[PuduLocation]] · [[PuduPick]] · [[pudu-android-host]] · [[pudu-android-routes]] · [[pudu-android-services]] · [[Std Mobile Stream]] · [[NATIVE-MOBILE]]
