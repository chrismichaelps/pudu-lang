---
type: module
path: "@root/website/src/Domain/Lesson.pudu"
fidelity: Active
tags: [website, domain, lessons]
aliases: [website Domain Lesson]
---
# Website Domain Lesson

The shape of one video lesson and the small rules that go with it. A lesson is an article, read from a Markdown file in
`website/lessons/`, together with its place in the course, the day it was published, the few words written on its cover,
and its recording.

A `Recording` holds what was measured when the lesson was prepared: a slug, a version, the length in seconds, the
languages its captions are offered in, its chapters, and its transcript. Both chapters and transcript are lists of `Mark`
values, each a number of seconds and the text shown beside it. The version is a short digest of how the recording is encoded and
of its original files, so a changed recording has a new address.

The module also holds the formatting that the pages and the structured data share. `clock` writes a length such as
`3:07`, `stamped` writes the same length as an ISO 8601 duration for search engines, and `moment` writes the `#t=` part
of an address that opens a recording at a second. `languageName` turns a caption code into the name shown in the player,
and `path` gives a lesson its page address under `/lessons`.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Mark` | record | a moment in seconds with the text shown there |
| `Recording` | record | what was measured from one recording |
| `Lesson` | record | the article, number, date, cover and recording of one lesson |
| `PATH` | const | the address of the course, `/lessons` |
| `path` | function | the page address of a lesson |
| `languageName` | function | the name a caption language is offered under |
| `clock` | function | a length or moment as the player shows it |
| `stamped` | function | a length as an ISO 8601 duration |
| `moment` | function | the `#t=` part of an address for a second |

## Invariants

- A recording's version changes whenever its encoding or any original file changes, so an address that names a version never
  changes what it answers.
- `clock` always writes seconds with two digits.
- `moment` writes whole seconds only, which is the form the player accepts.

## Grill Log

- **Q:** Why is the version a digest and not a counter? **A:** A counter would need someone to remember to bump it. A digest of the encoding and the originals changes on its own when either changes, and two identical preparations give the same address.
- **Q:** Why are chapters and transcript stored as the same kind of mark? **A:** Both are a moment and a line of text. One shape keeps the player, the transcript and the structured data reading the same values.
- **Q:** Why are languages named in one table? **A:** The player shows names such as English and Español. Any code without a name is shown as the code itself, so a new caption language appears without a code change in the player.

Resolved Grill Log: a lesson is an article plus its recording, and the module holds the one set of formats that the page, the player and the search data all share.

## Referenced by

[[website Domain Captions]] · [[website Service Lessons]] · [[website Service Lessons Preparing]] · [[website Seo]] · [[website View Lessons]] · [[website View Lessons Player]] · [[website Script Player]] · [[website lessons suite]] · [[website Domain Article]] · [[src/website/_MOC|Website source]]
