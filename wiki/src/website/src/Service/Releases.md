---
type: module
path: "@root/website/src/Service/Releases.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
grammar: "[[grammar/pudu]]"
aliases: [website Service Releases]
tags: [website, service, releases, download]
aliases: [Releases Service]
---

# Releases Service

## Purpose

Reads the published release that the download page offers, from the JSON document the build writes, and
pairs it with that version's release notes.

## Interface

```text
type Download = { os, arch, note, target, file, size, url, checksum }
type Release  = { version, tag, url, published, prerelease, releasesUrl, downloads, notes }
load(path: Str, notesDirectory: Str) -> Result[Release, SiteError.SiteError]
```

## Algorithm

`load` reads the document at `path` and decodes it. It requires `schemaVersion` to equal 1 and a
non-empty `downloads` list, and every download must carry all eight text fields. The release text fields
(`version`, `tag`, `url`, `published`, `releasesUrl`) are required. `prerelease` defaults to false. The notes
are read from `notesDirectory/<version>.md`; a missing notes file is an error naming the version.

## Negative Logic (Prohibited Paths)

- No request-time fetch. The document is read once, before any request.
- No partial page. A malformed download or an empty list returns `ReleasesInvalid` or `ReleasesEmpty`
  instead of offering a reader nothing to take.

## Grill Log

- **Q:** Why require the notes file rather than leaving the notes empty when it is missing? **A:** The page
  and the release must describe one version the same way. A missing file means the release was not
  published with its notes, which the site reports instead of hiding.
- **Q:** Why check `schemaVersion` before reading the fields? **A:** A document written under another schema
  may keep the same names with different meanings, so the reader refuses it outright.

## Referenced by

website/_MOC · [[Generate Releases]]
