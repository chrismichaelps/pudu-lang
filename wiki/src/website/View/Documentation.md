---
type: module
path: "@root/website/src/View/Documentation.pudu"
fidelity: Active
tags: [website, view, documentation]
aliases: [website View Documentation]
---
# Website View Documentation

Renders the standard library: the library map at `/modules`, one page per module, and one page per symbol.
Each page is in the reference frame of [[website View Layout]], with the library list of [[website View LibraryNav]]
beside the article and the banner bar above it.

- **Map.** `modules` writes one table per section of [[website Domain Library]], with a jump link for each. A
  row gives the module, its declaration count or child count, the sentence saying what it is for, and the
  modules beneath it. A catalogue module no section reaches is listed under Other.
- **Module.** `modulePage` opens with the module's summary, a count of its declarations, and a link to its
  source at the release's tag. Declarations are grouped by kind, with a tab for each kind. Each row carries its library letter from [[website Domain Declaration]] through `LibraryNav.kindMark`; these letters are a separate table from the package marks in [[website Domain Kinds]].
- **Symbol.** `symbols` lists every declaration of one name, each with its signature, source link, lifecycle
  line and documentation. The symbol path includes the kind, so a function and a type of one name do not collide.
- **Missing.** `missing` delegates to [[website View Dynamic]].

Each declaration row shows the source-derived signature. A lifecycle line gives the `since` version and the
stability. A provider sentence is added only for trait methods, from the kind prefix: a trait's required
method, or one implementation of a trait method for a type.

Documentation prose is rendered by [[website View Markdown]]. Summaries and single lines go through
[[website View MarkdownInline]], so a code span in a doc comment reads as code. A bare fence in a doc comment
is painted as Pudu.

## Interface

| Item | Purpose |
| --- | --- |
| `modules` | the library map |
| `modulePage` | one module's page, or nothing when the module has no declarations |
| `symbols` | the page of one symbol, listing every declaration of that name |
| `missing` | the not-found response |

## Invariants

- A catalogue module that no section names is still listed, under Other.
- A family with no module of its own shows its name as text, not as a link.
- Every page loads the tree, contents and copy scripts; the library is readable without them.
- Symbol descriptions for search engines are the summary with its markup removed.

## Grill Log

- **Q:** Can a module disappear from the library map? **A:** No; a catalogue module no section reaches is
  listed under Other.
- **Q:** Why is the kind part of the symbol path? **A:** So a function and a type with the same name cannot
  collide on a case-insensitive filesystem.
- **Q:** Add a notation guide to each declaration? **A:** No. _Rationale:_ a sentence repeated on every
  declaration is page furniture; only the trait-method sentence says something the kind does not.

Resolved Grill Log: signatures are prominent, prose is rendered from the source, and the view adds no facts
the source does not state.

## Referenced by

[[website Site]] · [[website View Docs]] · [[website View LibraryNav]] · [[website View Dynamic]]
