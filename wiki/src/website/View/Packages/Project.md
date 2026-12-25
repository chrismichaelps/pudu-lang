---
type: module
path: "@root/website/src/View/Packages/Project.pudu"
fidelity: Active
tags: [website, packages, view]
aliases: [website View Packages Project]
---
# Website Package Project

Renders a project's overview and its releases tab.

The overview shows the README under a `README.md` header, beside a side column of sections: Install
(the unversioned command with a copy button), Latest release (the version, its date, and a link to all
releases), Dependencies (each linked to its project when the registry knows it), Topics (each a link to
a keyword search), and Details (module root, licence, and the repository as `owner/repo ↗`). A project
without a release omits the Install, Latest release, and Dependencies sections. The README is read with
`Markdown.parseReadme`: its relative links open the package's source pages, and its relative images load
from the release's tag on `raw.githubusercontent.com` ([[website View MarkdownHtml]]). A project without a
README says so. The project summary belongs in the shared banner.

The releases tab opens with the shared tab heading ([[website View Packages Frame]]), then the latest
release as a block: a "Latest" tag, the version, the byline with publisher, date, and commit, its notes,
and its exact install command with a copy button beside a link to the source. Earlier releases follow
as a table of version (with a yanked tag where set), date, publisher, and commit.

An absent README title falls back to the package name as the page's primary heading.

See [[architecture/PACKAGES]] · [[website View Packages Frame]].

## Grill Log

- **Q:** Put the install command only in the banner's disclosure? **A:** Also in the overview's side
  column. _Rationale:_ it is the one action most readers came for, and a visible line with a copy
  button needs no disclosure.

Resolved Grill Log: release facts come from the immutable registry document; the view does not infer a version from a mutable GitHub tag.

## Referenced by

[[src/website/View/MarkdownHtml]] · [[Website source]]
