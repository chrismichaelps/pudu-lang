---
type: module
path: "@root/website/src/View/Packages/Frame.pudu"
fidelity: Active
tags: [website, packages, view]
aliases: [website View Packages Frame]
---
# Website Package Frame

Shared project header, owner marks, navigation tabs, package search box, and install panel.

The header is a site banner holding a breadcrumb (`Packages / owner / project`), the owner's avatar
and project name, the install panel, and an about block. The about block is tinted by the project
name, and holds the description and a facts line: the latest release, the licence when known, and
the GitHub star count (shortened by `shortCount` as `1.2k`) linking to the repository's stargazers.
Beneath the header, a bar holds the tabs (Overview, Source, Docs, Releases, Tickets, Contributions)
and the search box fixed to the project. Tickets and Contributions are native tabs backed by the
build snapshot. Child source and discussion pages may supply their own canonical address.

The install panel shows an exact command for the newest available release, a version picker, the
unversioned command and its 72-hour minimum-age note, an import line, and a clone command. It is
absent when no installable release exists. The panel opens as a native disclosure; its summary reads
Install, and Close when open. The script adds the picker's effect and the copy buttons.

**Owner marks.** `avatarSource` prefers the build's local avatar copy, then a GitHub-hosted avatar URL.
Beneath the image sits a mark drawn from the logo: a square split into one of its four two-tone letter
pairs with a round counter. `tone` chooses the pair from the name, so an owner or project keeps one
colour on every page. `avatar` loads lazily, for rows; `bannerAvatar` loads eagerly with high priority,
for the project banner and a profile header.

**Search box.** `searchBox` is the one package search form: a labelled field, a `/` key hint, a `?`
disclosure listing the query forms and keys, and a submit button. With a filter it carries a hidden
`filter` field and, unless fixed, a clear link; a fixed box (`data-filter-fixed`) is a project's own.
`tabHeading` is the heading every tab opens with (title, lead, optional action). `copyable` is a
command line with a copy button, used by the install panel, the overview, and releases. Kind marks come from [[website Domain Kinds]] through `Kinds.mark`, which the results, reference and suggestion views call.

See [[architecture/PACKAGES]] · [[website Service Packages]] · [[Package live search]].

## Grill Log

- **Q:** Host tickets and contributions? **A:** Render GitHub's public records as native read-only tabs and link to GitHub for posting and review. _Rationale:_ discovery stays on the package page while the repository retains the conversation. _Rejected:_ a second writable tracker.
- **Q:** What represents an owner without a usable avatar? **A:** A two-tone mark in one of the logo's letter pairs. _Rationale:_ it belongs to Pudu's own identity, stays recognisable at row and profile sizes, and invents no initials or illustration.
- **Q:** Give the project its own header style? **A:** No; the site banner, as on every page. _Rationale:_ one header across the site; the breadcrumb, facts line, and install control fit inside it.
- **Q:** One search form per page type? **A:** No; one builder. _Rationale:_ the catalogue, results, and project pages must behave identically under the script and without it.

Resolved Grill Log: a native disclosure keeps the install instructions available when script is unavailable; only published, non-yanked versions are selectable for new installs. Every search box submits to the full results page without script.

## Referenced by

[[Website Package Catalog]] · [[Website Package Discussion]] · [[Website Package Project]] · [[Website Package Reference]] · [[Website Package Suggestions]] · [[Website source]] · [[src/website/public/packages-avatars]] · [[src/website/public/packages-main]]
