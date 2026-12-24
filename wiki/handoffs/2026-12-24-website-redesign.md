---
date: 2026-12-24
topic: website-redesign
from_role: Architect
to_role: Builder
status: DONE
scope: "website/**"
tags: [handoff, website]
---

# Handoff — Website redesign

## Role transitions

| Role | Phase | Work |
|---|---|---|
| Architect | done | module pages for the Art layer, assets, browser program, banner, masthead, footer, finder, suggest and try; architecture page and MOC updated; old pudu view and script pages removed |
| Wiki parity | done | the views (including the multiplatform page and the playground layout with program arguments), Art, assets, playground, and packages pages match their sources; the CHANGELOG section and the architecture page are updated |
| Builder | done | the modules under `website/**` match the pages; the redesign is built and was checked in the browser at desktop and phone widths |

## Scope

Owned files: `website/**`. The wiki pages in `wiki/src/website/` and `wiki/architecture/WEBSITE.md` are the contract for those files.

## Exact next action

Deploy the site to production once the owner approves.
