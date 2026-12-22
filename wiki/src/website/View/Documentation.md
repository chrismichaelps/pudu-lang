---
type: module
path: "@root/website/src/View/Documentation.pudu"
fidelity: Active
tags: [website, view, documentation]
aliases: [website View Documentation]
---
# Website View Documentation

Renders the standard library index, module pages, symbol-family detail pages, and not-found
responses. `/modules` is a map of the library rather than a flat list: author, version, and counts
in a shared page banner, links to each section, then one table per [[website Domain Library]] section whose rows give a
module, its declaration count, the sentence saying what it is for, and the modules beneath it. A
catalogue module no section reaches is listed under Other, so nothing disappears. The language
documentation that replaced the hand-written guide is [[website View Docs]]. A symbol page lists every same-kind, same-name declaration and signature so
trait methods, implementations, and overloads remain visible at one stable canonical path. Kind is
part of the path so `stage` the function and `Stage` the type cannot collide on a case-insensitive
filesystem. Module and symbol pages also open with the shared page banner.

Each declaration starts with its source-derived signature, shown through `declared` ([[website Domain Entry]]): a signature that already opens with its kind is shown alone, and otherwise the kind follows the name. `lifecycleNote` adds the `since` version and stability as a metadata line, and `providerNote` adds a sentence only for trait-method kinds, chosen by prefix test on the kind: a trait's required method, or one implementation of a trait method for a type. Every other kind is written in full beside the signature and earns no sentence.

Documentation prose is rendered by the shared Markdown pipeline (`View.Markdown`), which turns the
exporter's untouched lines into paragraphs, examples, section headings, and cross-reference lists. The view adds no
notation guide of its own: a sentence repeated on every declaration is page furniture, not
documentation. The only sentence it still supplies names where a trait method comes from, which the
kind alone does not say.

The index shows a listed name when the catalogue has the module or the module has children. A family without a module of its own renders its name as plain text with a child count rather than a link, since `/module/<family>` has no page to open.

Resolved Grill Log: signatures are prominent, prose stays readable, and source-derived facts are not
rewritten in the view layer. Missing-page HTML delegates to the bounded dynamic view so edge fallback
and local routing use one no-index response.
Derived signature help is limited to stable language notation; parameter-specific prose remains
source-owned documentation and is not guessed by the view.
Summaries and documentation lines are the source's Markdown and render through
[[website View MarkdownInline]], so a code span written in a doc comment reads as code rather than as
backticks; every piece is still a text node. A symbol page's description, which a search engine
shows as text, takes the summary with its markup removed.

## Grill Log

- **Q:** Can a module disappear from the library map? **A:** No; a catalogue module no section reaches is listed under Other.
- **Q:** Why is the kind part of the symbol path? **A:** So a function and a type with the same name cannot collide on a case-insensitive filesystem.

## Referenced by

[[website Site]]
