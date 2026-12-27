---
type: module
path: "@root/website/src/View/Lessons.pudu"
fidelity: Active
tags: [website, view, lessons]
aliases: [website View Lessons]
---
# Website View Lessons

The pages of the video lessons: the course listing at `/lessons`, and one page for each lesson. Both are rendered on the
server, so the text of every lesson and the links to its parts are in the first response.

`index(siteUrl, held)` answers the listing. Its opening holds the course name, its description, and a count of lessons with
their total length, in minutes. Below it, a numbered grid of cards links to the lessons. Each card carries the cover words,
the length, the lesson number, the title and the summary. The page carries the `ItemList` structured data, which names
each lesson in order.

`page(siteUrl, held, slug)` answers a lesson, or nothing when no lesson has that slug. Its opening carries the course
link, the lesson number, the title and the player from [[website View Lessons Player]]. The page loads the lesson stylesheet,
the player script from [[website Script Player]], and the copy script for code blocks. Its body has the article, a dated line
with a link that edits the lesson on GitHub, and a transcript folded under "Read the transcript". Each transcript line is a link
to its moment in the recording. The side column is the course, with the current lesson marked, and a button to the next
lesson, or to the docs after the last one. On a site with a media address, the cover image of a lesson becomes the page's link preview.

The lesson's structured data is built by [[website Seo]] as a video object with its chapters as clips and its transcript as
text.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `SCRIPTS` | const | the scripts a lesson page loads |
| `COVERS` | const | the cover patterns, taken in turn |
| `index` | function | the course listing |
| `page` | function | one lesson's page, or nothing for an unknown lesson |

## Invariants

- A lesson page loads the player script and the lesson stylesheet, and no other page does.
- The course side column marks exactly one lesson as current, the one being read.
- The page's link preview is the lesson's poster, and the site's own image when the site has no media address.

## Grill Log

- **Q:** Render the lesson text on the server? **A:** Yes. The text, the transcript and the chapter links are useful without a script, and search engines read them from the first response.
- **Q:** Put the transcript beside the video or below it? **A:** Below the article, folded. The article stays first on a narrow screen, and the transcript is one click away.
- **Q:** Give the last lesson a next button? **A:** No. It links to the docs, which is where a reader goes after the course.

Resolved Grill Log: the course and each lesson are server-rendered pages, with the text first, the player above and the transcript folded below the article.

## Referenced by

[[website Web Routes]] · [[website App Static]] · [[website Service Lessons]] · [[website View Lessons Player]] · [[website Seo]] · [[website Service Assets]] · [[website Script Player]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
