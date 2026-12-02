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

The Java side of the JNI bridge of the Android host. The C host calls its static methods by name; each method forwards to the platform class that owns the work: [[PuduSystem]] for system requests, [[PuduNavigator]] for pages, [[PuduFetch]] for requests, and the others of this folder. Platform work runs on the main thread.

```java
final class PuduBridge
static void follow(Activity activity, int tag, String url)
static void keep(String text)
static void immersive(Activity activity, boolean on)
```

## Behavior

- `follow(int tag, String url)` forwards to `PuduSystem.follow`, which starts the URL only in an installed application and sends OPENED with the tag. It is called from `pudu_do_follow` of [[pudu-android-routes]].
- No check is made here. A URL with no scheme or no claiming application is answered false by [[PuduSystem]].

## Invariants

- Every answer carries the tag the C host passed in.
- Platform calls are made only on the main thread.

## Negative Logic

- No browser fallback in the bridge. FOLLOW reaches the non-browser path only.
- No decision is taken here; the bridge only forwards.

## Dependencies and consumers

Called by [[pudu-android-host]] and [[pudu-android-routes]] through JNI. Forwards to [[PuduSystem]], [[PuduNavigator]], [[PuduFetch]] and [[PuduActivity]]. Program side: [[Std Mobile System]].

## Resolved Grill Log

- **Q:** Why does the bridge not check the URL? **A:** The check belongs with the platform lookup in [[PuduSystem]], which knows whether an application claims the URL. A check here would duplicate that lookup.

## State restoration (#1098)

- `keep(String text)` forwards to `PuduSystem.keep`, which holds the text. It is called from `pudu_do_keep` of [[pudu-android-routes]]. It reports nothing.

## Immersive mode (#1102)

- `immersive(boolean on)` forwards to `PuduSystem.immersive`, which hides or shows the system bars. It is called from `pudu_do_immersive` of [[pudu-android-routes]]. It reports nothing.

## Referenced by

[[src/_MOC]] · [[PuduSystem]] · [[pudu-android-host]] · [[pudu-android-routes]] · [[pudu-android-services]] · [[NATIVE-MOBILE]]
