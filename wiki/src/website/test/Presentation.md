---
type: test
path: "@root/website/src/Test/Presentation.pudu"
fidelity: Active
tags: [website, test, presentation]
aliases: [website test Presentation]
---
# Website Test Presentation

Checks what a reader sees of the shared presentation parts. It builds a small search index and checks
the ranked matches and the suggestion markup, including that user text is escaped. It renders the
masthead, the icons, the declaration forms, the tones, and the library's own bar and tree, and asserts
their markup.

The assets the browser build makes are listed as not held by a checkout, so a test does not assume
them. The suite holds 16 assertions.

## Cases

| Case | Kind | Expectation |
| --- | --- | --- |
| ranked search | success | the query matches the name it names first |
| suggestions | success | matches render as list items with the declaration's signature |
| hostile query | failure | markup in the query is escaped, not rendered |
| icons | success | each icon kind renders one hidden SVG |
| declaration forms | success | each kind has one form with a unique anchor |

## Grill Log

- **Q:** Render full pages in this suite? **A:** No. _Rationale:_ page-level checks live in the
  application suite; this one fixes the parts that every page shares. _Rejected:_ full-page snapshots.

Resolved Grill Log: the presentation suite checks shared parts in isolation, so a regression names the
part it broke.

## Referenced by

[[website Service Search]] · [[website View Suggest]] · [[website View Masthead]] · [[src/website/_MOC|Website source]]
