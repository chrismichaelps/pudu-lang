---
type: module
path: "@root/website/src/Service/Documents.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
grammar: "[[grammar/pudu]]"
tags: [website, service, documents]
aliases: [Documents Service]
---

# Documents Service

## Purpose

Loads the Markdown documents the site publishes: the repository's conduct, contributing, and security files,
and the site's own community, privacy, and brand pages.

## Interface

```text
PUBLISHED : Array[(Str, Str)]        (slug, file) pairs, relative to the repository root
type Document  = { slug, file, lines }
type Documents = { pages: Array[Document] }
load(root: Str) -> Result[Documents, SiteError.SiteError]
find(documents: &Documents, slug: Str) -> Option[Document]
```

## Algorithm

`load` reads every file in `PUBLISHED` under `root` once and splits each into lines. The first unreadable
file returns `DocumentUnreadable` with its path. `find` returns the first document with the given slug.

## Negative Logic (Prohibited Paths)

- No file is read at request time. The site starts only after every document loads.
- No Markdown is rendered here. The stored lines are the input to the page renderer.

## Grill Log

- **Q:** Why stop the site from starting when a document cannot be read? **A:** A footer link that answers
  with nothing is a broken page the reader cannot recover from. Failing at start-up makes the fault visible
  before anyone is served.
- **Q:** Why do the first three documents come from the repository root? **A:** Contributors read those
  files in the repository, so the site renders the same copy and the two cannot drift apart.

## Referenced by

website/_MOC
