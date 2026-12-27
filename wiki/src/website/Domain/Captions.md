---
type: module
path: "@root/website/src/Domain/Captions.pudu"
fidelity: Active
tags: [website, domain, lessons, captions]
aliases: [website Domain Captions]
---
# Website Domain Captions

Reads the caption files of a lesson and the chapter list written in its recording's description. Captions are kept as
SubRip files, the form the video tools write. The module reads them into timed cues, converts them to the WebVTT form that
browsers play, and joins the spoken words into the transcript that the lesson page shows.

`cues` reads a SubRip file into `Cue` values in milliseconds, and answers nothing when any block has no time line. `webVtt`
keeps every line and changes only the decimal comma of each time to a full stop, which is the form browsers require.

`chapters` finds the line `CHAPTERS` in a description and reads the lines after it, each beginning with a clock such as
`1:07`, until a line that does not begin with one. A description with no such heading gives nothing, and so does one whose
heading is followed by no chapter.

`transcript` joins the cues into paragraphs. A paragraph is closed when a chapter begins, when the silence before the next
cue is at least 1200 milliseconds, or when the paragraph has reached 260 characters. Each paragraph keeps the start of its
first cue, so a transcript line can open the recording where it is said.

`encoded` writes marks as JSON for the recordings document that the site reads back.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Cue` | record | one caption with its start and end in milliseconds |
| `cues` | function | the cues of a SubRip file, or nothing when a time is missing |
| `webVtt` | function | a SubRip file in the WebVTT form |
| `chapters` | function | the chapters listed in a description, or nothing |
| `transcript` | function | the spoken words as paragraphs, split at chapters |
| `encoded` | function | marks as a JSON list |

## Invariants

- A paragraph of the transcript never crosses into the next chapter.
- Each transcript mark starts at the start of the first cue it holds, in whole seconds.
- `chapters` reads a clock of two or three parts, minutes and seconds or hours, minutes and seconds.

## Grill Log

- **Q:** Why convert SubRip to WebVTT here and not when the site is built? **A:** The conversion is a few lines of text work that depends only on the caption file. Doing it at preparation keeps one copy of the captions and gives the player a file it can read directly.
- **Q:** Why does a chapter end a paragraph? **A:** A chapter is a place a reader jumps to. A transcript line that spans two chapters would open at the first one and hide where the second begins.
- **Q:** Why a fixed limit of 260 characters for a paragraph? **A:** A long paragraph is hard to scan in a list. The limit closes a paragraph at a caption boundary, so no caption is ever split.

Resolved Grill Log: the caption module reads the files once, keeps the words with their times, and cuts the transcript at chapters so each line opens the right moment.

## Referenced by

[[website Service Lessons Preparing]] · [[website Domain Lesson]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
