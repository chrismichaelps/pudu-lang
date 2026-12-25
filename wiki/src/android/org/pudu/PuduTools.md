---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduTools.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, tools, image, location]
aliases: [Android Tools]
---

# Android Tools

## Purpose and interface

Native tools for a Pudu app on Android: image editing, video thumbnails, compass heading, geocoding
in both directions, settings and other system intents, and clipboard inspection. Background jobs
moved to [[PuduJob]] (#1301).

Events used include `IMAGE_EDITED` (86), `THUMBNAIL_READY` (87) and `HEADING` (88). Entry points:

- `imageEdit` resizes, rotates and re-encodes an image at a given quality.
- `videoThumb` returns a still frame at a time offset in milliseconds.
- `watchHeading` starts or stops compass heading updates.
- `geocode` and `reverseGeocode` convert between an address and a position in millionths of a
  degree.
- `bgTask` schedules a background job with a minimum interval in seconds.
- `launchIntent` opens a system target by code, action and URI.
- `clipQuery` and `clipSetImage` read and write the clipboard.

## Grill Log

- **Q:** Why are positions in millionths of a degree? **A:** The surface and map code use the same unit, so a position passes between them unchanged.
- **Q:** How is a system intent chosen? **A:** `launchIntent` takes a numeric target code, an action and a URI, and the target code selects the system target.

## Referenced by

[[Android Host]]
