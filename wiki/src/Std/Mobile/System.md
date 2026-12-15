---
type: module
path: "@root/lib/Std/Mobile/System.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, native, ui, system]
aliases: [Std Mobile System]
---

# Std Mobile System

## Purpose and interface

Pure description of the system requests a program makes of the platform: open a URL, share text, copy and paste text, and set the status bar. Each request is a commit, like the alert of [[Std Mobile Feedback]]. The module builds the instructions and the words that carry them; it performs no I/O. The answers come back as events that [[Std Mobile View]] decodes: `Opened`, `Shared` and `Pasted`. Words are spelled by [[Std Mobile Stream]], and the reports are decoded by [[Std Mobile Events]].

Exports:
- `type Bar = Automatic | LightText | DarkText`: the status bar style. Codes 0, 1 and 2 in that order, read by `barCode`.
- `barCode(bar: Bar) -> UInt32`: the code of a status bar style.
- `open(tag: UInt32, url: Str) -> Bytes`: a commit that asks the platform to open a URL. The answer is `Opened(tag, Bool)`.
- `openInApp(tag: UInt32, url: Str) -> Bytes`: a commit that asks the platform to open a URL only in an installed application that claims it, never in a browser. The answer is `Opened(tag, Bool)`: `true` when an application opened it, `false` when none claims it or the URL has no scheme.
- `share(tag: UInt32, text: Str) -> Bytes`: a commit that shows the system share sheet with the text. The answer is `Shared(tag, Bool)`.
- `copy(text: Str) -> Bytes`: a commit that places the text on the system clipboard. It reports nothing.
- `paste(tag: UInt32) -> Bytes`: a commit that reads the system clipboard. The answer is `Pasted(tag, text)`.
- `statusBar(style: Bar, hidden: Bool) -> Bytes`: a commit that sets the status bar style and whether it is hidden. It reports nothing.
- `printHtml(jobName: Str, html: Str) -> Bytes`: a commit presenting the platform print sheet for `html` under `jobName`.

## Behavior

- `open` names the tag its answer reports and the URL text. A URL the platform cannot read is answered `Opened(tag, false)` at once, without a request to the platform's opener.
- `share` answers once, when the share sheet closes. `Shared(tag, true)` means the person shared the text; `false` means the sheet was dismissed.
- `paste` answers with the clipboard's text. When the clipboard holds no text the answer is `Pasted(tag, "")`.
- `statusBar` is a standing setting. It holds until a later commit sets it again.

## Keyboard and back (#990)

- `dismissKeyboard() -> Bytes`: KEYBOARD 77 with no words. It reports nothing.
- `handleBack(on: Bool) -> Bytes`: BACK 78. With `on` true, the platform's back gesture or button answers BACKED instead of its own action. With `on` false, the gesture returns to the platform. It reports nothing. The answer arrives as `Backed` in [[Std Mobile Events]].
- Both are standing commits, like `statusBar`. Neither writes a node.

## Invariants

- Every request that reports an answer carries a tag, and the answer carries the same tag. A program matches an answer to its request by tag.
- Status bar codes come from the constant table of `Bar`. No code is chosen by an if-ladder.
- No request writes a node into the view tree. `copy` and `statusBar` report nothing, and `open`, `share` and `paste` report exactly one answer each.

## Negative Logic

- No view. A system request is not a node: it has no place in the tree, no reconciliation and no persistent state in the view. Keeping it out of the tree means a dismissed sheet or an opened URL cannot linger as a node the program must remove.
- No stored answer. The module never records what the platform answered; the program receives it as an event.
- No platform call. The effects are made by the host in [[iOS Host System]] and [[PuduSystem]].
- No read of the clipboard by the program on its own. Reading happens only when the program asks with `paste`.

## Dependencies and consumers

Depends on [[Std Mobile Stream]] for the OPEN, SHARE, COPY, PASTE and STATUS instructions. Consumers: [[Std Mobile View]], which decodes the `Opened`, `Shared` and `Pasted` events; the host [[iOS Host System]] and the Android host [[PuduSystem]]; the example [[Services Example]]; and the fixture [[Uses Mobile System]].

## Grill Log

- **Q:** Why commits rather than view nodes? **A:** A system request is a one-shot effect with a reported outcome, as an alert is. A node would stay in the tree after the request finished, and a status bar setting has no place in a tree at all. _Rejected:_ a view node per request, which would need the program to remove each one after its answer.
- **Q:** Why does Android report that a share was shown rather than that it was shared? **A:** The platform's chooser does not report which target the person picked or whether they finished, so the host cannot see the outcome. Android reports `Shared(tag, true)` once the chooser opens. iOS reports the completion of its share controller, which does carry the outcome. A program that needs the exact result must not rely on the Android answer.
- **Q:** Why does an unreadable URL answer false at once? **A:** The platform's opener would answer asynchronously with the same refusal. Answering at once keeps the program's pending request from waiting on a call that cannot succeed.
- **Q:** Why is the status bar a commit and not part of a screen? **A:** The status bar belongs to the scene, not to any one screen. A setting carried by a screen would reset whenever the screen changed.

- **Q:** A new event for the answer? **A:** No; OPENED already says whether an application opened the URL, and FOLLOW's false means exactly that none claimed it.
- **Q:** Android before API 30 has no non-browser flag; refuse there? **A:** No; comparing the resolved handler with the default browser gives the same answer for the common case, and an ambiguous chooser is treated as claimed because the person still picks an application.

## Pickers and system touches (#991)

- `badge(count: Int)`: BADGE 83. A negative count is written as 0, which clears the badge. Ignored on Android.
- `secure(on: Bool)`: SECURE 84. Blocks screenshots and recordings on Android; ignored on iOS.
- `toast(text: Str)`: TOAST 85. Shows the text briefly over the content; reports nothing.

Hosts: [[pudu-ios-pick]] and [[PuduPick]].

## System sheets (#994)

- `shareFile(tag: UInt32, path: Str)`: SHARE_FILE 86. Shows the share sheet with the file at `path`; answered by SHARED (26). Android shares only files under the cache directory, see [[PuduFiles]].
- `requestReview()`: REVIEW 87. Asks the platform to show its rating prompt. The platform may decline to show it and never reports; Android ignores it.

Hosts for the sheets: [[pudu-ios-compose]] and [[PuduCompose]].

## Open in an installed application (#1094)

- `openInApp(tag, url)`: FOLLOW (149), written by `follow` of [[Std Mobile Stream]]. It differs from `open` in one respect: a URL that only a browser could open is answered `Opened(tag, false)`, so the program can fall back to its own in-app view.
- The answer reuses OPENED (25). No new event exists for it.

## State restoration (#1098)

- `keep(text: Str) -> Bytes`: KEEP 150 with the text. A commit that holds the text for restoration if the system ends the program while it is in the background. A later `keep` replaces the text. It reports nothing. A restored text arrives as `Restored(text)` in [[Std Mobile View]].
- Programs keep the text small: a few kilobytes of ids and positions, not data. Android saves the text in the activity's saved state, which the platform limits in size.
- The text is not written to [[Std Mobile Storage]]. Storage outlives a person quitting the program, and restoration must not.

### Grill Log (continued)

- **Q:** Why not reuse Storage.write? **A:** Storage outlives a person quitting; restoration must not, so a fresh start stays fresh. The platform paths keep that distinction.
- **Q:** Why a text and not structured state? **A:** The program owns its encoding; the host only carries bytes it never reads, as for links and pastes.
- **Q:** Deliver RESTORED before or after the first render? **A:** It is queued at launch like LINKED; the program reads it with its first events and redraws.

## Immersive mode (#1102)

- `immersive(on: Bool) -> Bytes`: IMMERSIVE 151 with the flag. With `on` true the platform hides the system bars (the status bar, the home indicator and the navigation bar) and keeps edge gestures for the program: on iOS every edge is deferred, and on Android the transient bars return on a swipe. With `on` false the platform's bars come back and the status bar is the one the program last set with `statusBar` (STATUS 50). It reports nothing. It is a standing setting, like `keep` and `statusBar`.

### Grill Log (continued)

- **Q:** Fold this into STATUS? **A:** No; STATUS styles the status bar and is shipped; immersive also covers the home indicator, navigation bar and edge gestures, and leaving it restores the STATUS choice.
- **Q:** Defer every edge? **A:** Yes while immersive; a game owns the whole surface, and the system still answers a second swipe.

## Referenced by
 · [[Viewer Example]]
[[src/Std/_MOC]] · [[Std Mobile View]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[Std Mobile Feedback]] · [[NATIVE-MOBILE]]
