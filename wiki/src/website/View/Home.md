---
type: module
path: "@root/website/src/View/Home.pudu"
fidelity: Active
tags: [website, view, search]
aliases: [website View Home]
---

# Website View Home

Renders the home page and the ranked result list. The page opens with the shared `hero-banner`
(the component the package catalogue opens with), with a roaming pudu behind its top edge
([[website View Pudu]]): the release pill, one sentence on what Pudu is,
Start learning and Download actions, the API search box, and concrete example queries. Below it, the
type-shape example sits beside its explanation and the module panel follows on its own row. When the
package snapshot holds projects, the most-starred projects from `Packages.featured` appear as cards
(name, description, latest release, stars) with links to the catalogue and the Dependencies chapter;
with none, the section is absent. Short
code-first sections then explain the first program, typed failure and references, and the library.

Each card carries `data-package="@owner/repo"` and separate latest/star spans so
[[Package featured hydration]] can refresh counts from the live `GET /packages/suggest` answers
without a redeploy. The static snapshot stays the first paint and the SEO baseline; hydration only
replaces text and never structure. Failure or no script leaves the snapshot values.

Resolved Grill Log: keep the result density close to a reference index while preserving touch targets.
The result page delegates to the bounded dynamic view so static, local, test, and Lambda paths render
one implementation.

## Grill Log

- **Q:** What does the home page show when the package snapshot is empty? **A:** The featured packages section is absent.
- **Q:** Does live hydration change the page structure? **A:** No; hydration replaces only text, and failure or a missing script leaves the snapshot values.

## Referenced by

[[website Site]]
