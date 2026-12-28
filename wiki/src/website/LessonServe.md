---
type: module
path: "@root/website/src/LessonServe.pudu"
fidelity: Active
tags: [website, entry, lessons, development]
aliases: [website LessonServe]
---
# Website LessonServe

A small server for a developer's machine, so the site can play the recordings without the stored copies. It is run as
`lesson-serve <output> [port]`, where `<output>` is the directory that [[website LessonPrepare]] wrote. The port defaults to
8091, and the server listens on `127.0.0.1` only.

It prints the line `PUDU_MEDIA_URL=http://127.0.0.1:<port>`. Setting that value makes the site point its players at this
server. Every file below the output directory is served at its relative path. A file with an unknown extension is not served,
and a path that leaves the directory is refused.

A request with a `Range` header gets the part asked for, with status 206 and a `Content-Range` header. A range that starts
past the end of the file gets 416. Every answer allows any origin to read it and says that the server accepts byte ranges,
so a player can seek.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `main` | function | starts the server on the given port and prints the media address |
| `answered` | function | the file or part of a file that a request asks for |
| `shared` | function | adds the origin and range headers to an answer |

## Invariants

- The server listens on the loopback address only.
- A path is served only when it stays inside the output directory.
- Only the media types a recording has are served.

## Grill Log

- **Q:** Why serve ranges? **A:** A player seeks by asking for a byte range. Without ranges, a reader who moves along the timeline would wait for the whole file.
- **Q:** Why the loopback address only? **A:** The server has no authentication and serves files from a local directory. Only the developer's own machine should reach it.
- **Q:** Why a separate server and not the site? **A:** The site is compiled to serve pages and must not hold a path to the local recordings. A separate program keeps the two apart, and the site only needs the address.

Resolved Grill Log: the local server answers byte ranges for the recording's media types on loopback only, so a developer can work on the player without uploading.

## Referenced by

[[website LessonPrepare]] · [[website Service Lessons Storing]] · [[Website Dev Script]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
