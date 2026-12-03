---
type: module
source: packages/pudu/v0.1/lib/Std/Mobile/Style.pudu
tags: [mobile, style, ui]
---

# Std Mobile Style

Composable mobile styling helpers over `Std.Mobile.Theme`, `Std.Mobile.View`, and `Std.Mobile.Control`.

## Exports

- `Spec`, `plain`, `apply`: declarative typography, semantic role, material surface, and animation wrapper.
- Surface wrappers: `card` (`Theme.Regular`), `glass` (`Theme.Thin`), `panel` (`Theme.Thick`).
- Typography & semantic role helpers: `largeTitle`, `title`, `headline`, `subheadline`, `body`, `callout`, `footnote`, `caption`, `muted`, `accent`, `danger`, `primaryButton`, `dangerButton`.
- Composite iOS/Android components: `iconLabel`, `badge`, `metric`, `brandedTheme`.

## Grill Log

- Q: Should `Style.apply` emit extra platform nodes when fields are `None`?
  A: No — it only wraps `Styled`, `Painted`, `Surfaced`, and `Animated` when explicitly specified, keeping zero node overhead.
