---
type: module
path: "@root/website/src/LessonPrepare.pudu"
fidelity: Active
tags: [website, entry, lessons, media]
aliases: [website LessonPrepare]
---
# Website LessonPrepare

The program that turns finished recordings into what the site streams. It is run by hand as `lesson-prepare <recordings>
<output>`. The recordings directory holds one subdirectory for each lesson, named with its number first, such as
`01-first-program`. The number is dropped from the slug, so the slug is `first-program`, which is also the lesson's address.

The program reads the subdirectories in sorted order, prepares each one through [[website Service Lessons Preparing]], and
prints the slug, the version and the length of each. A directory whose name does not begin with a number is skipped. When no
lesson is found, the program stops with an error. Once every lesson is prepared, it writes the recordings document to
`website/data/lessons.json`, the file the site reads.

The program does not upload anything. Its output directory is what [[website LessonUpload]] sends and what
[[website LessonServe]] serves on a developer's machine.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `main` | function | prepares every lesson directory and writes the recordings document |
| `slugOf` | function | the slug of a directory name, or nothing when it has no number |

## Invariants

- The document is written only after every lesson has been prepared, so a failed run leaves the previous document in place.
- Lesson directories are read in sorted order, so the document lists the lessons in the same order each time.
- The program holds no secret and reads no environment setting except its two arguments.

## Grill Log

- **Q:** Why a command and not a step of the site build? **A:** Encoding takes a long time and needs ffmpeg. The site build should stay fast and not depend on video tools. The preparation is run when a recording changes.
- **Q:** Why write the document only at the end? **A:** A half-written document would describe a course with missing lessons. Writing it last means the site only ever reads a complete set.
- **Q:** Why does the number in the directory name not appear in the address? **A:** The address names the lesson, not its order. Its order comes from the lesson file, so a lesson can be renumbered without changing its link.

Resolved Grill Log: the preparation program is a manual step that encodes every lesson directory and writes the document last, so the site reads only complete sets.

## Referenced by

[[website Service Lessons Preparing]] · [[website Service Lessons]] · [[website LessonUpload]] · [[website LessonServe]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
