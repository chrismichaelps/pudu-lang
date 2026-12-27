---
type: module
path: "@root/website/src/Constants/Media.pudu"
fidelity: Active
tags: [website, constants, lessons, media]
aliases: [website Constants Media]
---
# Website Constants Media

The settings of the lesson recordings, in one place. The sizes, the segment length, the frame rate, the audio bit rate and
the file names of a recording are all written here, and `RECIPE` joins them into one text that every version is digested
from.

There are three renditions, each a `Rendition` record with a name, a height, a constant quality, a peak bit rate and an
H.264 level: 1080 at quality 24 with a 1800 kilobit peak, 720 at quality 24 with a 900 kilobit peak, and 480 at quality 25
with a 450 kilobit peak. The levels step down from 4.1 to 3.0, so older phones can decode each size. The single MP4 is made
from the 720 size, and the sound is shared by every size in a directory named `audio`.

The file names are `master.m3u8` for the playlist that names every size, `index.m3u8` for each size's own playlist,
`video.mp4` for the single file, `poster.jpg` for the cover, and `.vtt` for each caption file. `MEDIA_TYPES` gives the
media type of each extension a recording has. Anything else is not stored.

`VERSION_LENGTH` sets how many characters of the digest name a version, which is twelve.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Rendition` | record | one size a recording is prepared in |
| `RENDITIONS` | const | the three sizes, largest first |
| `SINGLE_SIZE` | const | the size the single MP4 is made from |
| `SOUND` | const | the directory of the shared sound track |
| `FRAME_RATE`, `SEGMENT_SECONDS`, `AUDIO_BITRATE` | const | the encoding settings |
| `RECIPE` | const | the settings joined into the text every version is digested from |
| `VERSION_LENGTH` | const | the number of digest characters in a version |
| `STREAM`, `SINGLE`, `PLAYLIST`, `POSTER`, `CAPTION_EXTENSION` | const | the file names of a recording |
| `STREAM_TYPE`, `SINGLE_TYPE` | const | the media types of the playlist and the MP4 |
| `MEDIA_TYPES` | const | the media type of each extension a recording has |

## Invariants

- Changing any setting in this module changes `RECIPE`, so every recording gets a new version and no address changes what it
  answers.
- Each rendition's name is also its directory name, and the single file is made from one of them.
- `MEDIA_TYPES` holds exactly the extensions that a recording's files use.

## Grill Log

- **Q:** Why keep the settings as constants and not in a configuration file? **A:** A setting changes what every stored address means. Keeping them in the compiled source means a change is reviewed with the code that uses it, and the recipe string shows the change in the version.
- **Q:** Why these three sizes? **A:** They are the sizes the player offers a reader to choose from as the connection changes, and each one has a level that older phones decode. The sizes are a choice of the site and can be changed by changing this module.
- **Q:** Why is the quality fixed and not the bit rate? **A:** A recording of a screen is still for most of its length. A fixed quality keeps the text sharp, and the peak bit rate limits the moments that move.

Resolved Grill Log: every encoding and naming choice of a recording lives in one module, and the recipe string makes any change visible in the version.

## Referenced by

[[website Service Lessons Preparing]] · [[website Service Lessons Storing]] · [[website Seo]] · [[website View Lessons]] · [[website View Lessons Player]] · [[website Service Assets]] · [[website Constants]] · [[website lessons suite]] · [[src/website/_MOC|Website source]]
