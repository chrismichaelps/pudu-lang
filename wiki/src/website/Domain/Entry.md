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

`declared` is the one form a declaration's header takes for display. A signature that already opens
with its kind (`fn name(...)`, `type Name`) is shown alone; otherwise the kind is placed after the
name. [[website View Documentation]] renders every declaration through `declared`.

## Grill Log

- **Q:** Why does `declared` check the opening word rather than always prefixing the kind? **A:** A
  signature written with its kind already reads correctly, and prefixing it again would print
  `fn fn name`. _Rationale:_ the check keeps every declaration to one kind word.

- **Q:** Should signatures be re-rendered by the site? **A:** No; compiler-rendered signatures and provider labels are preserved as text.
- **Q:** How are function kinds grouped in routes? **A:** Concrete and trait-qualified function kinds share the stable fn URL category, so overload families stay together.

## Referenced by

[[website Site]]
