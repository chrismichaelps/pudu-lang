---
type: module
path: "@root/website/src/Service/Docs.pudu"
fidelity: Active
tags: [website, service, documentation]
aliases: [website Service Docs]
---
# Website Service Docs

Loads the language documentation. `read` gives the chapters of one directory through [[website Service Folder]], in
reading order: each `.md` file is one source, its `address` is `docs/` and the name without its extension or its
leading number, its `file` is the repository path `website/docs/<name>` that the page's source link uses, and its
`text` is the file as written. A file is named `NN-slug.md`; the number orders the chapters and is left out of the
address, so a chapter can move without its address changing. The chapter "Types from types" is `29-type-templates.md`, served at `/docs/type-templates`. Two documents at one address are refused by `publish` in [[website Service Articles]], not by this service.

`among` keeps the published articles whose address starts with `docs/` as a `Docs` value. `find` answers the chapter
at a slug, and `neighbours` answers the chapters before and after an address as a pair of options, for reading the
documentation in order.

The service knows files and text, not HTML: turning a chapter's text into markup belongs to
[[website View Markdown]]. Chapters are read once, before any request, beside the API catalogue and the blog. An
unreadable directory, an empty one, or a chapter that cannot be read returns `DocsUnreadable`, which stops the site
from starting.

## Grill Log

- **Q:** Why is there no table of contents file for the pages? **A:** Two files that must agree drift, and a page added without its entry would be invisible. The numeric prefix orders pages instead.
- **Q:** Is the page address tied to its file name? **A:** No. The number is left out of the address, so a page can move without its address changing.
- **Q:** Why does parsing live outside the service? **A:** The service reads files and names addresses. Turning text into markup is the view's work, which keeps the dependency rule in [[architecture/WEBSITE]] intact.

Resolved Grill Log: the chapters are read once in file-name order and addressed without their numbers; a chapter that cannot be read stops the site from starting.

## Referenced by

[[website Site]] · [[website Service Folder]] · [[website View Docs]] · [[website Seo]]
