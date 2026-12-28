---
type: module
path: "@root/website/src/Service/Lessons.pudu"
fidelity: Active
tags: [website, service, lessons]
aliases: [website Service Lessons]
---
# Website Service Lessons

The course of video lessons. The lessons are Markdown files in `website/lessons/`, one file a lesson, and the recordings are
described by a JSON document that `LessonPrepare` writes into `website/data/lessons.json`. `read` loads the lesson files
through [[website Service Folder]] and gives each file the address `lessons/` and its slug.

`among` builds the course. For each lesson file it reads the header with the front-matter splitter of the Markdown
package and requires two entries, `date` and `cover`. The date must pass `Posts.isDate`. The article published from the file
must exist, and a recording with the same slug must be in the document. A lesson's number is its place in the file order,
so the lessons are taken in the order `Folder.read` returns the files. A lesson that fails any of these checks stops the whole course, and
the refusal names the file.

`recordings` reads the document and refuses it when its `schemaVersion` is not the one this module reads, which is
`SCHEMA_VERSION`. Every entry must have a positive length, a non-empty version, a slug, the caption codes, the chapters
and the transcript.

`address` builds the address of one file of a recording: the media base, the slug, the version, and the file name. It
answers nothing when the site has no `PUDU_MEDIA_URL`, so the page shows the text without a video. The version in the
address is what keeps a stored file from changing.

The queries are `find`, which answers the lesson at an address, `after`, which answers the lesson with the next number,
and `paths`, which lists the lesson addresses for the sitemap and the prerender.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Lessons` | record | the course in order, and the media address |
| `SCHEMA_VERSION` | const | the shape of the recordings document this site reads |
| `read` | function | the lesson files of a directory, as sources |
| `recordings` | function | the recordings the document holds |
| `among` | function | the course built from the sources, the articles and the recordings |
| `find` | function | the lesson at a slug |
| `after` | function | the lesson that follows one |
| `paths` | function | the address of every lesson |
| `address` | function | the address of one file of a recording, or nothing without a media address |

## Invariants

- `among` refuses the whole course for one lesson that is not complete. No partial course is returned.
- A lesson's address is `lessons/` and its slug, and `find` answers nothing for any other address.
- `address` is built only from the recording's slug and version, so each address names one set of bytes.
- The order of the course is the order of the file names.

## Grill Log

- **Q:** Why are the lessons files and the recordings a separate document? **A:** The article is written by hand and reviewed with the other text of the site. The recording is measured from video files that are too large for the repository, so its measurements live in a document that the preparation step writes.
- **Q:** Why does a missing recording stop the site? **A:** A lesson without its recording would show a course entry with nothing behind it. Failing at start-up names the file before any reader is served.
- **Q:** Why is the media address optional? **A:** A developer working on the site may not have the recordings. The site still builds and serves every lesson's text, and the page says that this copy has no video.

Resolved Grill Log: the course is the lesson files joined to their recordings, refused as a whole when one part is incomplete, and each media address carries the version that keeps it unchanged.

## Referenced by

[[website Service Lessons Preparing]] · [[website Service Lessons Storing]] · [[website Site]] · [[website Seo]] · [[website Prerender]] · [[website Web Routes]] · [[website Error]] · [[website Domain Lesson]] · [[website View Lessons]] · [[website View Lessons Player]] · [[website lessons suite]] · [[website Service Folder]] · [[src/website/_MOC|Website source]]
