---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduSystem.java"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, native, android, system, clipboard, intent]
aliases: [PuduSystem, Native Android System]
---

# PuduSystem

## Purpose and interface

System requests on the Android host: opening a URL, opening a URL only in an installed application, the share chooser, the clipboard and the status bar. The class is called from [[PuduBridge]] when an OPEN, SHARE, COPY, PASTE or STATUS instruction arrives, and its reports go through [[PuduBridge]] as OPENED (25), SHARED (26) and PASTED (27) of [[Std Mobile Events]]. It runs on the main thread, where the activity is.

```java
final class PuduSystem
static final int OPENED = 25, SHARED = 26, PASTED = 27;
static String kept;
static final int AUTOMATIC = 0, LIGHT_TEXT = 1, DARK_TEXT = 2;
static void open(int tag, String url)
static void follow(int tag, String url)
static void share(int tag, String text)
static void copy(String text)
static void paste(int tag)
static void vibrate(int durationMs)
static void printHtml(String jobName, String html)
static void immersive(boolean on)
static void restyle()
static void status(int style, boolean hidden)
```

## Behavior

- `open` builds an `Intent.ACTION_VIEW` on the URL and starts it. When no activity handles the intent, the start fails and OPENED is sent with 0. Otherwise OPENED is sent with 1.
- `follow` never starts a browser. On API 30 and later it starts an `ACTION_VIEW` intent on the URL with `FLAG_ACTIVITY_REQUIRE_NON_BROWSER`; an `ActivityNotFoundException` sends OPENED with 0 and a started intent sends OPENED with 1. Below API 30 the flag does not exist, so `follow` resolves the intent's default activity and the default activity of a plain http browsing intent. When nothing resolves, or both resolve to the same package (the browser), OPENED is sent with 0. Otherwise the intent is started and OPENED is sent with 1.
- `share` builds an `Intent.ACTION_SEND` of plain text and starts it through `Intent.createChooser`. SHARED is sent with 1 once the chooser is shown. The host cannot see which target the person chose or whether they finished, so the answer is not the outcome of the share.
- `copy` places the text on the `ClipboardManager` as a plain text clip.
- `paste` reads the primary clip and coerces its first item to text with `coerceToText`. When there is no clip the text is empty. PASTED is sent with the text.
- `status` records the style and the hidden flag, calls `restyle`, then shows or hides the status bar. Hiding and showing use the `statusBars` type of the controller on API 30 and later. Before API 30 the hidden state uses the system UI visibility flags, which hide the status bar through the fullscreen flag.
- `restyle` applies the chosen status bar text color alone, so a hidden bar stays hidden. Dark text is set for the DARK_TEXT choice, and for AUTOMATIC when [[PuduChrome]] reports a light Surface; light text is used otherwise. On API 30 and later the appearance goes through `WindowInsetsController`; before that, through the light status bar flag of the system UI visibility. It is called from `PuduBridge.surface` after the colors are recorded, so the bar follows each repaint.
- A style code outside 0 to 2 is refused with the same defect text as the iOS host.

## Invariants

- OPENED, SHARED and PASTED each carry the tag of the request they answer.
- A FOLLOW answer is `true` only when an application other than the browser was started.
- A status change is applied only from the main thread, where the window is.
- The clipboard is written and read only when the program asks for it.

## Negative Logic

- No outcome for a share. SHARED reports that the chooser was shown, not that anything was shared.
- No retry of a failed open. A missing handler is reported as 0.
- No read of the clipboard except by PASTE.
- No change to the navigation bar. Only the status bar is set.
- No browser fallback. `follow` never starts a browser; below API 30 the browser is identified by comparing packages, not by a flag.

## Dependencies and consumers

Depends on `android.content.Intent`, `android.content.ClipboardManager`, `android.view.WindowInsetsController` and the system UI flags, the activity of [[PuduActivity]], and [[PuduChrome]] for the Surface luminance that automatic text color reads. Called by [[PuduBridge]]. Its iOS counterpart is [[pudu-ios-system]]. Program side: [[Std Mobile System]].

## Grill Log

- **Q:** Why does Android's share answer differ from iOS? **A:** The chooser runs in another application and does not report the target or the outcome to the caller. The only fact the host has is that the chooser opened. The iOS controller reports completion, so the two answers are not the same measure, and the program is told this in [[Std Mobile System]].
- **Q:** Why does automatic follow the Surface and not the night mode? **A:** The program can fix its own appearance, and the status bar sits over that ground. Automatic reads the Surface in effect, so dark text goes on a light ground and light text on a dark one, whatever the device's night setting.
- **Q:** Why two status bar paths? **A:** API 30 added the controller that hides and shows the status bar. Older versions need the visibility flags, so the host supports both rather than setting a minimum API for this feature.

- **Q:** A new event for the answer? **A:** No; OPENED already says whether an application opened the URL, and FOLLOW's false means exactly that none claimed it.
- **Q:** Android before API 30 has no non-browser flag; refuse there? **A:** No; comparing the resolved handler with the default browser gives the same answer for the common case, and an ambiguous chooser is treated as claimed because the person still picks an application.

## State restoration (#1098)

- `PuduBridge.keep(String state)` stores the text in the static field `kept`, replacing any earlier one. It reports nothing. [[PuduActivity]] reads `kept` when the activity saves its state.
- Called through [[PuduBridge]] from `pudu_do_keep` of [[pudu-android-routes]].

## Immersive mode (#1102)

- `immersive(on)` on API 30 and later hides or shows the system bars through the window's `WindowInsetsController`. Hiding hides the status bar and the navigation bar, and a swipe from an edge reveals the transient bars. Showing them again restores the status bar style the program last chose with STATUS.
- Below API 30 the same request sets the immersive sticky, fullscreen and hide-navigation system UI flags; showing clears them and restores the STATUS choice.
- The request is applied only on the main thread, where the window is. It reports nothing.

### Grill Log (continued)

- **Q:** Fold this into STATUS? **A:** No; STATUS styles the status bar and is shipped; immersive also covers the navigation bar and edge gestures, and leaving it restores the STATUS choice.

## Referenced by

src/android/org/pudu/_MOC · [[PuduBridge]] · [[PuduActivity]] · [[pudu-ios-system]] · [[Std Mobile System]] · [[NATIVE-MOBILE]]
