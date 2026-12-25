---
type: module
path: "@root/website/src/View/Packages/Reference.pudu"
fidelity: Active
tags: [website, packages, view]
aliases: [website View Packages Reference]
---
# Website Package Reference

Renders the latest release's generated public API catalogue by module and declaration. It uses the
standard library catalogue reader and inline documentation renderer.

The tab opens with the shared tab heading, then a two-column layout: a module index (a `Modules` nav
of links to each module's anchor) beside the modules. Each module is a heading over a list of its
declarations. A row shows the kind mark from [[website Domain Kinds]] (`Kinds.mark`), shared with search, the name and signature as one linked line, the kind word, and the documentation beneath
as paragraphs. Each declaration carries an anchor of its module, kind, and name, which the search
results and the Docs links address.

A project with no generated catalogue shows the heading and a line saying no API reference exists yet.

See [[architecture/PACKAGES]] · [[website Service Catalog]] · [[website Service Packages]].

## Grill Log

- **Q:** One card per declaration? **A:** No; rows in a list. _Rationale:_ readers scan names and
  signatures down a column, and cards spent space and borders on every entry.

Resolved Grill Log: absent generated documentation gets an explicit empty state; no declaration is invented from raw source text.

## Referenced by

[[Website source]]
