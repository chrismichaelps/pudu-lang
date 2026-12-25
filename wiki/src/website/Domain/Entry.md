---
type: module
path: "@root/website/src/Domain/Entry.pudu"
fidelity: Active
tags: [website, domain, api]
aliases: [website Domain Entry]
---
# Website Domain Entry

Defines one documented public declaration and one ranked search hit. Values contain no HTML or HTTP.
It derives a route category from the compiler's display kind: concrete and trait-qualified function
kinds all belong to the stable `fn` URL category, while type, trait, and constant remain distinct.

Resolved Grill Log: preserve compiler-rendered signatures and provider labels as text; derive only
the bounded route category needed to keep overload families together.

## Grill Log

- **Q:** Should signatures be re-rendered by the site? **A:** No; compiler-rendered signatures and provider labels are preserved as text.
- **Q:** How are function kinds grouped in routes? **A:** Concrete and trait-qualified function kinds share the stable fn URL category, so overload families stay together.

## Referenced by

[[website Site]]
