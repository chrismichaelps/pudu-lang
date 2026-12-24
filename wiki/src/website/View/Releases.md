---
type: module
path: "@root/website/src/View/Releases.pudu"
fidelity: Active
tags: [website, view, releases]
aliases: [website View Releases]
---
# Website Releases View

Renders the current release's notes below the plain banner "Release notes". The page opens with a header
holding the version, the publication date, a pre-release tag when the release is one, a download button and
the GitHub link. The published notes follow as blocks rendered by [[website View Markdown]]. The page ends with
a line linking to the full releases list.

## Interface

| Item | Purpose |
| --- | --- |
| `page` | the release notes page for one release |

## Invariants

- The notes are the release's published notes, parsed and not rewritten.
- The pre-release tag appears only for a pre-release.
- The download button goes to the download page, where every archive is listed.

## Grill Log

- **Q:** Rewrite release notes for this page? **A:** No; render the published notes. _Rationale:_ readers
  should see the release record that accompanied the archive.
- **Q:** Put the archive list here? **A:** No. The download page holds the archives and checksums, so the notes
  page links to it.

Resolved Grill Log: the page shows the published notes under a header of version, date and state.

## Referenced by

[[website Service Releases]] · [[website View Download]] · [[website View Markdown]] · [[src/website/_MOC|Website source]]
