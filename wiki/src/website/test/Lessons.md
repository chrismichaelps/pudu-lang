---
type: module
path: "@root/website/src/Test/Lessons.pudu"
fidelity: Active
tags: [website, tests, lessons]
aliases: [website lessons suite]
---
# Website Lessons Suite

Checks the video lessons. The fixtures are built in code: two recordings, `first` and `second`, each 125 seconds long, with
captions in English and Spanish and the chapters of a small description. Each lesson is an article written in memory with a
header, so a refusal names the one entry it breaks. The suite builds the course through the same `among` as the site.

The suite checks that:

- captions are read with their times, a caption without a time is refused, and the WebVTT form keeps the spoken commas;
- chapters end where their list does, a description without a chapter heading has none, and the transcript joins what is said
  together and starts a new line at a chapter;
- the recordings document is read back as it was written, and a document of another shape or a missing file is refused;
- a lesson needs a date, a cover and a recording, a bad date is named, and lessons are numbered in order with each leading to
  the next;
- the course lists every lesson with its length and the count of lessons;
- the page is complete without a script, with a source for each encoding and its codecs, Spanish captions and the text, and
  nothing of a recording is fetched before play, so `preload="none"` is present and there is no autoplay or poster;
- a chapter is shown as escaped text and links to its moment, and a lesson is described to search engines as a video;
- a site without recordings still shows the lesson text and no video element, and an address with no lesson has no page;
- the player script wires every control the page has by its `data-player` name;
- one run makes every encoding with its own video arguments and the shared sound, and the picture is split once for each;
- every file is stored with the universal MP4 last, a stored lesson is not sent again, a stopped upload goes on past what is
  there, a refused file stops the lesson before it can be found, and a bucket that is already there is used;
- a secret key is sent alone, and an older key also as a token;
- only a recording's kinds of file are stored.

The stub storage in the suite records the paths it is asked for, so the order of sending can be checked.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `main` | function | runs the suite and reports its failures |

## Invariants

- The suite never reads the repository's lesson files or the recordings document, so it runs without the videos.
- Each refusal is built in code, so the failing check names the one entry it breaks.
- The storage calls are checked through a stub, so no network is used.

## Grill Log

- **Q:** Read the repository's own lessons in this suite? **A:** No. The lessons are not on every machine, and the suite must run without the recordings. The site's start-up check reads them, so a broken lesson still fails before the site starts.
- **Q:** Check the upload order? **A:** Yes. The universal MP4 must be the last file sent, and a lesson found before its other encoding is stored would be a real fault that the reader sees.
- **Q:** Check the player's controls by name? **A:** Yes. A control on the page with no script, or a script name with no control, would fail silently in a browser, so the suite compares the two lists.

Resolved Grill Log: the suite runs on code-built fixtures and a stub storage, checks each refusal by its one entry, and compares the player's controls with the page.

## Referenced by

[[website Domain Captions]] · [[website Service Lessons]] · [[website Service Lessons Preparing]] · [[website Service Lessons Storing]] · [[website View Lessons]] · [[website View Lessons Player]] · [[website Script Player]] · [[website Api Storage]] · [[website Api Supabase Carriage]] · [[website Api Supabase Gateway]] · [[website Constants Media]] · [[website Constants Supabase]] · [[website regression suite]] · [[src/website/_MOC|Website source]]
