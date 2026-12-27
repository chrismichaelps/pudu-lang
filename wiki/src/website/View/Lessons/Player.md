---
type: module
path: "@root/website/src/View/Lessons/Player.pudu"
fidelity: Active
tags: [website, view, lessons, player]
aliases: [website View Lessons Player]
---
# Website View Lessons Player

The markup of a lesson's video player. `player` builds the section `#player` that holds the recording, and the script of
[[website Script Player]] draws its controls over the browser's own player.

The section has four parts. The bar holds the chapter tabs, each a link with its start in seconds, and a play button. The stage
holds the video element, a cover button that starts playback, a caption line and a status line. The video element lists one
source for each encoding in `Constants.Media`, in that order, each with the media type that names its codecs. It lists one caption track for each language of the
recording, with its name. The element has no autoplay and no poster, and its preload is `none`. The controls row holds play,
the seek range with a tick at each chapter, the clock, mute, the volume range, the captions choice, the speed choice, and full screen.

The speeds are 0.75, 1, 1.25, 1.5 and 2 times, and 1 is chosen. The captions choice starts at off. Each chapter that starts after
the beginning has a tick on the seek range at its place along the length.

When the site has no media address, `player` builds a plain block that says this copy has no recordings. The lesson text
below it is still shown.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `player` | function | the player section of a lesson, or a note when there are no recordings |

## Invariants

- The video element is not fetched before play, so `preload` is always `none`.
- Each `data-player` name written here is one the script looks up, and the view tests check that each is present.
- The tick positions are whole percentages of the recording's length.

## Grill Log

- **Q:** Use the browser's own controls only? **A:** No. The site's controls show the chapters and the transcript links, and they match the site's look. The browser's controls stay underneath when the script does not run.
- **Q:** Show the sources in order? **A:** The browser takes the first source whose `type` names codecs it can decode, and passes over the others without fetching them. The smaller encoding is listed first, and the universal MP4 last, so every browser has a file it can play.
- **Q:** Show a cover before play? **A:** Yes. The cover is a button, so the first action of a reader is to start the recording, and nothing of it is fetched until then.

Resolved Grill Log: the player is one section with a chapter bar, a stage that fetches nothing until play, and a controls row that the script enhances.

## Referenced by

[[website View Lessons]] · [[website Script Player]] · [[website Constants Media]] · [[website Domain Lesson]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
