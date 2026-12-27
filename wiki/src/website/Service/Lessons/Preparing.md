---
type: module
path: "@root/website/src/Service/Lessons/Preparing.pudu"
fidelity: Active
tags: [website, service, lessons, media]
aliases: [website Service Lessons Preparing]
---
# Website Service Lessons Preparing

Makes a lesson's recording ready to be served. `LessonPrepare` calls it once for each lesson directory. The directory holds
the recording as an MP4 file, the cover image, the caption files in English and Spanish, and a description that lists the
chapters. The English captions are the ones spoken, so the transcript is read from them.

`prepare` gives each recording a version first. The version is a digest of the recipe in `Constants.Media` and of every
byte of the originals, shortened to twelve characters. If the directory for that version already holds a master playlist,
nothing is encoded again. Otherwise the recording is encoded into a new directory. The chapters are read from the
description and must be present, and the transcript is cut from the English captions at those chapters.

`make` builds the directory beside its place, in a directory named with `.partial`, and moves it into place only when every
step has finished. A run that stops leaves only the partial directory, which the next run removes before it starts again.

The encoding is one ffmpeg run. It splits the picture into three sizes, 1080, 720 and 480, each with its own quality and
peak bit rate, and writes the sound once as a shared track. It writes HLS segments of four seconds with a master playlist
that names the three sizes and the sound. A second ffmpeg run copies the 720 size and the sound into one MP4 with the
index placed at the front, for browsers that cannot read HLS. A third run makes the poster from the cover.

`document` writes every prepared recording as JSON with the schema version. `prepare` reads the length with ffprobe and
rounds it to the nearest second.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `prepare` | function | prepares one recording and answers its measurements |
| `document` | function | the recordings as the JSON document the site reads |
| `encoding` | function | the ffmpeg arguments that make the HLS sizes and the sound |
| `single` | function | the ffmpeg arguments that make the one MP4 file |

## Invariants

- A version directory is complete when it holds the master playlist, and the master playlist is written last.
- A partial directory never has the name of a finished version.
- The English captions are the first caption language and the transcript source.
- The recipe in `Constants.Media` is part of every version, so a change of settings gives every recording a new address.

## Grill Log

- **Q:** Why three sizes at fixed quality and not one size at a chosen bit rate? **A:** A recording of a screen holds still for most of its length, so a fixed quality keeps the text sharp, and the peak bit rate caps the moments that move. Three sizes let a browser pick one for its connection.
- **Q:** Why is one MP4 kept as well as the HLS sizes? **A:** Some browsers do not play HLS. The MP4 is a single file of the 720 size, so those browsers still get one picture and the sound.
- **Q:** Why build in a partial directory? **A:** A stopped run must not leave a directory that looks finished. The version is only named once every part is in place.
- **Q:** Why is the version a digest of the originals? **A:** A new recording, a new cover, or new captions must produce a new address. A digest of the recipe and the originals changes exactly when one of them does.

Resolved Grill Log: a recording is encoded once per version into three sizes, a shared sound and one MP4, built beside its place and moved in only when complete.

## Referenced by

[[website LessonPrepare]] · [[website Service Lessons]] · [[website Service Lessons Storing]] · [[website Constants Media]] · [[website Domain Captions]] · [[website Domain Lesson]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
