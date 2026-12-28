---
type: module
path: "@root/website/src/Service/Articles.pudu"
fidelity: Active
tags: [website, service, articles, docs]
aliases: [website Service Articles]
---
# Website Service Articles

Publishes the written articles. It is the one place the site meets the documentation package: it
hands the package the article sources and turns the built pages into [[website Domain Article]]
records. Everything the site shows of an article comes from this module.

Each source is written as `<address>.md`, and the package builds the set in one run with warnings
treated as errors. Two articles at one address are refused before the build, and a link to an address
that no page answers is an error naming the file and line, so a page cannot be published with a broken
link. Links that start with a slash are rewritten to the article's relative path during the build and
back to the site's own address afterwards.

Generated markup is mapped to the site's class names by a const list of pairs: code blocks, tables and
the token colours. The copy button of a code block is written hidden and shown by the script.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `publish` | function | builds every source and returns the articles, or one message naming each finding |
| `MARKUP` | const | the generator-to-site class mapping |

## Invariants

- Addresses are unique; a duplicate is refused before the build starts.
- A link to an unknown page or section is a build error, never a broken page.
- The generator's name is not published.

## Grill Log

- **Q:** Let the site render articles without the package? **A:** No. _Rationale:_ one generator keeps
  links, sections and code blocks identical across the reference and the articles. _Rejected:_ a
  second markdown path in the site.
- **Q:** Warn on broken links and still publish? **A:** No. _Rationale:_ a warning is read by no one at
  deploy time; the build fails instead. _Rejected:_ warnings only.

Resolved Grill Log: the articles are built by the documentation package in one run, every link is
checked before publication, and the output is mapped to the site's own classes.

## Referenced by

[[website Service Docs]] · [[website Domain Article]] · [[website Service Documents]] · [[website View Documentation]] · [[src/website/_MOC|Website source]]
