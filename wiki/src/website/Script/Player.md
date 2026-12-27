---
type: module
path: "@root/website/src/Script/Player.pudu"
fidelity: Active
tags: [website, script, lessons, player]
aliases: [website Script Player]
---
# Website Script Player

The script of the lesson player, written in Pudu through `Std.Web.Script` and rendered to JavaScript once while the site is
compiled. `SOURCE` holds the rendered text, and `Assets` serves it at `lessons/player.js`. The page loads it only on a lesson
page.

The script draws the site's controls over the browser's own player. The browser still chooses what to fetch and when, and
nothing of a recording is fetched before the reader presses Play, because the video element is written with
`preload="none"`. Without the script, the browser's own controls stay in place.

The script finds its parts inside the element `#player`: the video, the status line, the caption line, the play and toggle
buttons, the seek range, the volume range, the mute button, the clock, the captions choice, and the chapter tabs. It keeps four states for the page: loading,
playing, paused and failed. A play request that the browser aborts is not a failure. A failure of the last source is the
recording's failure, because the browser tries each source in turn.

The keys answer while the focus is inside the player. Space and `k` play or pause, `m` mutes, `c` moves through the
captions, `f` takes the player full screen, and the left and right arrows move five seconds. The up and down arrows change
the volume by ten of its hundred steps, and unmute when they raise it. A focused link or select keeps its own keys, Space keeps its meaning on a button, the arrow keys keep their meaning on both the seek range and the volume range, and a key with the meta, control or alt
modifier is left to the browser.

The volume range counts loudness from 0 to 100. Its lowest point mutes and leaves the video's volume as it was, so the mute button brings back the loudness last heard. The range, its fill and its spoken value follow the video's `volumechange` event, so the keys, the button and the range always agree. The style sheet hides the range on a device without hover, where only the device's own buttons set the volume.

An address with a `#t=` part, such as `#t=67`, opens the recording at that second, and the script follows a change of the
address. Each chapter tab and each transcript line is a link to its moment, so the same address works from either place.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `SOURCE` | const | the rendered JavaScript of the player |

## Invariants

- The script is generated at compile time, so the served file and the tests read the same text.
- The page's `data-player` names are the names the script looks up, and the view test checks that each one is on the page.
- A keypress that the player answers calls `preventDefault`, so the page does not also scroll.

## Grill Log

- **Q:** Why write the script in Pudu and not as a hand-written JavaScript file? **A:** The site's other source is Pudu, and the same checks cover it. The script is a small set of statements that the library builds as a tree and renders once, so its names and selectors are checked when the site is compiled.
- **Q:** Why does the script not fetch the recording itself? **A:** The browser already fetches video well, with range requests for the file it picked. Driving the fetch from the script would duplicate that work, so the script only draws the controls.
- **Q:** Why a fixed set of keys? **A:** A reader of a lesson expects the usual video keys. The set is small enough to list on the page, and each key that a control already uses keeps its meaning.
- **Q:** Why does the lowest point mute and not set the volume to zero? **A:** A volume of zero would leave the mute button with nothing to bring back.

Resolved Grill Log: the player script is generated from Pudu at compile time, leaves loading to the browser, and answers a fixed set of keys inside the player.

## Referenced by

[[website Service Assets]] · [[website View Lessons]] · [[website View Lessons Player]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
