---
type: module
path: "@root/website/src/Constants/Media.pudu"
fidelity: Active
tags: [website, constants, lessons, media]
aliases: [website Constants Media]
---
# Website Constants Media

The settings of the lesson recordings, in one place. The encodings, the frame rate, the key frame distance, the sound, and
the file names of a recording are all written here. `Preparing` joins the encoder arguments of every encoding and of the
sound into the text that every version is digested from, so a change here gives every recording a new version.

There are two encodings, each an `Encoding` record with the file it is written to, the media type that names its codecs,
and the video arguments that make it. The first is `video-av1.mp4`, a smaller encoding that a browser takes when it can
decode it. The second is `video.mp4`, an H.264 encoding at high profile and level 4.0 that every device plays. `UNIVERSAL`
names the second file, which is the one a recording is complete without.

The first is at the recorded 1440 lines and the second at 1080, the most its level allows. Both are written as a whole MP4 file, with the index placed at
the front so playback starts while the file arrives. The sound is one mono track at 56 kilobits per second, at 48 kHz, and
it is copied into each file. The frame rate is 30, and a key frame comes every 8 seconds, which is the distance a player
can start from when a reader seeks.

The file names are `video-av1.mp4` and `video.mp4` for the two encodings, `poster.jpg` for the cover, and `.vtt` for each
caption file. `MEDIA_TYPES` gives the media type of each extension a recording has. Anything else is not stored.

`VERSION_LENGTH` sets how many characters of the digest name a version, which is twelve.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Encoding` | type | one encoding of a recording: its file, its media type, its height and its video arguments |
| `UNIVERSAL` | const | the file every device plays, and the file a recording is complete without |
| `ENCODINGS` | const | the two encodings, the smallest first and the universal one last |
| `FRAME_RATE` | const | the frames per second of every encoding |
| `KEYFRAME_SECONDS` | const | the distance between key frames, in seconds |
| `AUDIO` | const | the sound arguments shared by every encoding |
| `VERSION_LENGTH` | const | the number of digest characters in a version |
| `POSTER`, `CAPTION_EXTENSION` | const | the file names of the cover and the caption files |
| `MEDIA_TYPES` | const | the media type of each extension a recording has |

## Invariants

- Changing any setting in this module changes the digest of every version, so no address changes what it answers.
- `UNIVERSAL` is the file of the last entry of `ENCODINGS`, and it is the only encoding every device decodes.
- `MEDIA_TYPES` holds exactly the extensions that a recording's files use.

## Grill Log

- **Q:** Why keep the settings as constants and not in a configuration file? **A:** A setting changes what every stored address means. Keeping them in the compiled source means a change is reviewed with the code that uses it, and the version digest changes with it.
- **Q:** Why are there two encodings and not one? **A:** A browser that can decode the smaller encoding takes it, and every other browser takes the universal file. The smaller one is offered first so that it is the one a capable browser downloads.
- **Q:** Why is the quality set by the encoder and not by a bit rate? **A:** A recording of a screen is still for most of its length. A constant quality keeps the text sharp, and the encoder spends bits only where the picture moves.
- **Q:** Why are there no smaller sizes? **A:** A minute of a lesson's screen at 1440 lines took 2.93 MB with the older codec at its earlier settings, 1.47 MB with the present H.264 settings, and 0.69 MB with the newer codec. The similarity of the first is 0.9983, and that of the newer codec is 0.9984, so the newer codec is at least as faithful at less than a quarter of the first size. A smaller frame would cost sharpness on the text that a lesson is about, and the full size already costs less than the older encoding did at its own settings, so no smaller size is kept.

Resolved Grill Log: every encoding and naming choice of a recording lives in one module, and the version digest makes any change visible in the address.

## Referenced by

[[website Service Lessons Preparing]] · [[website Service Lessons Storing]] · [[website Seo]] · [[website View Lessons]] · [[website View Lessons Player]] · [[website Service Assets]] · [[website Constants]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
