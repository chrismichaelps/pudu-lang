---
type: module
path: "@root/website/src/Service/Docs.pudu"
fidelity: Active
tags: [website, service, documentation]
aliases: [website Service Docs]
---
# Website Service Docs

Loads the language documentation. `read` lists every `.md` file in one directory, sorts the names,
and returns one `Articles.Source { address, file, text }` per file: `address` is `docs/` plus the
name without its extension or leading number, `file` is the repository path `website/docs/<name>`
that the page's source link uses, and `text` is the file as written. A file is named `NN-slug.md`;
the number orders the chapters and is left out of the address, so a chapter can move without its
address changing.

`among` keeps the published articles whose address starts with `docs/` as a `Docs` value. `find`
answers the chapter at a slug, and `neighbours` answers the chapters before and after an address
as a pair of options, for reading the documentation in order.

The service knows files and text, not HTML: turning a chapter's text into markup belongs to
[[website View Markdown]]. Chapters are read once, before any request, beside the API catalogue; an
unreadable directory, an empty one, or a chapter that cannot be read returns `DocsUnreadable`, which
stops the site from starting.

Resolved Grill Log: a table of contents file was rejected in favour of the ordering number, because
two files that must agree drift and a page added without its table entry would be invisible.
Parsing was kept out of the service so the dependency rule in [[architecture/WEBSITE]] holds.

## Grill Log

- **Q:** Why is there no table of contents file for the pages? **A:** Two files that must agree drift, and a page added without its entry would be invisible; the numeric prefix orders pages instead.
- **Q:** Is the page address tied to its file name? **A:** No; the number is left out of the address, so a page can move without its address changing.

## Referenced by

[[website Site]]
