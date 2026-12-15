---
type: module
path: "@root/website/scripts/generate-releases.mjs"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, scripts, releases, download]
aliases: [Generate Releases]
---

# Generate Releases

## Purpose

Writes the download table's data, `website/data/releases.json`, from the latest published release, so the
download page is static and never calls the forge at request time.

## Interface

```text
node website/scripts/generate-releases.mjs [--repository owner/name] [--out path]
```

Defaults: repository `chrismichaelps/pudu-lang`, output `website/data/releases.json`. A `GITHUB_TOKEN`
environment variable, when set, is sent as a bearer token. The output is a JSON document with
`schemaVersion: 1`, `version`, `tag`, `url`, `published`, `prerelease`, `releasesUrl`, and `downloads`.

## Algorithm

The script reads the first 20 releases and skips drafts. It takes the first published release and fetches
the text of each `.sha256` asset, keyed by archive name. For each `.tar.gz` asset it matches a known target
(`linux-amd64` or `darwin-arm64`), records the operating system, architecture, note, file, byte count,
size in megabytes to one decimal place, download URL, and the published checksum. Downloads are sorted by
operating system, then architecture. The script exits with status 1 when no release is published or no
recognised archive is found.

## Negative Logic (Prohibited Paths)

- No archive is recalculated locally; the checksum is the one the release publishes.
- No target outside the known list is offered.
- The page never fetches the forge itself; only this build step does.

## Grill Log

- **Q:** Why read the release once at build time rather than per request? **A:** A rate limit or an
  outage at the forge cannot take the download page down, and the CDN serves a file with no API wait.
- **Q:** Why fetch the checksum instead of computing it? **A:** The page then shows exactly the checksum the
  release published, so it cannot disagree with the archive it offers.

## Referenced by

website/_MOC · [[Releases Service]]
