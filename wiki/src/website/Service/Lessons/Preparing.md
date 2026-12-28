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

`prepare` gives each recording a version first. The version is a digest of how it is made, which is the encoder arguments
of `encoding` and the settings of `Constants.Media`, and of every byte of the originals, shortened to twelve characters.
If the directory for that version already holds `video.mp4`, nothing is encoded again. Otherwise the recording is encoded
into a new directory. The chapters are read from the description and must be present, and the transcript is cut from the
English captions at those chapters.

`make` builds the directory beside its place, in a directory named with `.partial`, and moves it into place only when every
step has finished. A run that stops leaves only the partial directory, which the next run removes before it starts again.

The encoding is one ffmpeg run. It takes the picture at the frame rate, and splits it into one copy for each encoding in
`Constants.Media`. Each copy is encoded with that encoding's video arguments, a key frame every 8 seconds, and the same
mono sound track at 56 kilobits per second, and is written as a whole MP4 file with the index at its front. The smaller
encoding is written first and the file every device plays is written last. A second ffmpeg run makes the poster from the
cover.

`document` writes every prepared recording as JSON with the schema version. `prepare` reads the length with ffprobe and
rounds it to the nearest second.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `prepare` | function | prepares one recording and answers its measurements |
| `document` | function | the recordings as the JSON document the site reads |
| `encoding` | function | the ffmpeg arguments that make every encoding of a recording |

## Invariants

- A version directory is complete when it holds `video.mp4`, and `video.mp4` is written last.
- A partial directory never has the name of a finished version.
- The English captions are the first caption language and the transcript source.
- The encoder arguments and the settings in `Constants.Media` are part of every version, so a change of either gives every recording a new address.

## Grill Log

- **Q:** Why two encodings of the whole recording and not several sizes? **A:** The recording of a screen is still for most of its length, so one large picture per codec keeps the text sharp. The smaller encoding is the one a capable browser takes, and the universal file covers every other browser.
- **Q:** Why is the universal file written last? **A:** Its presence says that the recording is complete. A run that stops before it leaves a directory that is not yet a finished version, and the next run makes it again.
- **Q:** Why build in a partial directory? **A:** A stopped run must not leave a directory that looks finished. The version is only named once every part is in place.
- **Q:** Why is the version a digest of the originals? **A:** A new recording, a new cover, or new captions must produce a new address. A digest of the encoder arguments and the originals changes exactly when one of them does.

Resolved Grill Log: a recording is encoded once per version into one whole MP4 file per codec, with a shared sound, built beside its place and moved in only when complete.

## Referenced by

[[website LessonPrepare]] · [[website Service Lessons]] · [[website Service Lessons Storing]] · [[website Constants Media]] · [[website Domain Captions]] · [[website Domain Lesson]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
