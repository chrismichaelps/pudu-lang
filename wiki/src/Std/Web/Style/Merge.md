---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Style/Merge.pudu"
fidelity: Active
tags: [module, stdlib, web, css, style]
aliases: [Std Web Style Merge]
---

# Std.Web.Style.Merge

## Purpose and interface

Deduplication for stylesheets assembled from many component sheets. Removes repeated declarations and repeated top-level statements without changing the cascade result.

Exports:

- `compactDecls(decls)`: drops a declaration only when an identical property and value appears again.
- `mergeSheets(sheets)`: joins component sheets and keeps one copy of each statement that renders identically.
- `renderDedup(sheet)`: renders a sheet, keeping one copy of each repeated top-level statement.

## Algorithm and invariants

- Each helper keeps the last copy of every repeated key, in its original order. Later CSS wins the cascade, so the last copy is the one whose position decides the outcome. Keeping the first copy changes the winner in sequences such as A, B, A.
- `compactDecls` keys on property and value together. A property repeated with a different value is a fallback (`height: 100vh` then `height: 100dvh`) and is kept.
- `mergeSheets` and `renderDedup` key statements on their rendered text, so two statements that differ only in whitespace produced by the same builder still collapse.

## Dependencies and consumers

Depends on `[[Std Web Style]]`. Consumed by `[[UsesWebStyleScript]]` and component libraries that compose sheets.

## Resolved Grill Log

- **Q:** Why keep the last copy of a repeated statement instead of the first?
  **A:** The cascade resolves by position, so for a sequence A, B, A the final A decides every property it sets. Keeping the first A moves it before B and changes the rendered result. _Rejected:_ first-occurrence dedupe, which is the common set-based approach and is wrong for CSS.

- **Q:** Why keep both values of a property repeated with different values?
  **A:** Progressive-enhancement fallbacks depend on the order: a browser that does not know the second value uses the first. Dropping by property name alone would remove the fallback. _Rejected:_ deduplicating by property name.

- **Q:** Why key on rendered text rather than on the structure of each statement?
  **A:** The rendered text is the value the browser sees, so two statements are merged only when they are identical in the output. _Rejected:_ structural equality over the builder records, which would miss equal output from different builders.

## Referenced by

[[Std/_MOC]] · [[Std Web Style]] · [[UsesWebStyleScript]]
