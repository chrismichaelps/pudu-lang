---
type: module
path: "@root/website/src/Service/Documents.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
grammar: "[[grammar/pudu]]"
tags: [website, service, documents]
aliases: [Documents Service, website Service Documents]
---

# Documents Service

## Purpose

Loads the Markdown documents the site publishes: the repository's conduct, contributing, and security
files, and the site's own community, privacy, and brand pages, which live under `website/pages/`.

## Interface

```text
PUBLISHED : Array[(Str, Str)]     (address, file) pairs, relative to the repository root
read(root: Str) -> Result[Array[Articles.Source], SiteError.SiteError]
```

Each `Articles.Source` holds `address` (the slug), `file`, and the file's `text`. The address is the
page's path under the document route.

## Algorithm

`read` reads every file in `PUBLISHED` under `root` once, in order. Each text has every repository link
of the form `](wiki/` rewritten to the repository's source address, so a link into the wiki opens on the
repository. The first unreadable file returns `DocumentUnreadable` with its path.

## Negative Logic (Prohibited Paths)

- No file is read at request time. The site starts only after every document loads.
- No Markdown is rendered here. The stored text is the input to the article renderer.

## Grill Log

- **Q:** Why stop the site from starting when a document cannot be read? **A:** A footer link that answers
  with nothing is a broken page the reader cannot recover from. Failing at start-up makes the fault visible
  before anyone is served.
- **Q:** Why do the first three documents come from the repository root? **A:** Contributors read those
  files in the repository, so the site renders the same copy and the two cannot drift apart.

## Referenced by

website/_MOC
