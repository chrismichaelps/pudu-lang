---
type: module
path: "@root/website/src/Domain/Declaration.pudu"
fidelity: Active
tags: [website, domain, declaration]
aliases: [website Domain Declaration]
---
# Website Domain Declaration

What a module can declare, and how each kind is presented. `DeclarationKind` is a closed kind with eight
members: `Type`, `Template`, `Trait`, `Function`, `Constant`, `Foreign`, `Derive` and `Attribute`. `Template` is marked `t` and `Attribute` is marked `a`.

`FORMS` is a const table with one `Form` per kind. A form gives the word the catalogue files a
declaration under, the heading and anchor of its group on a module's page, and the letter that marks
it in the tree and in the tabs. `formOf` looks up the form of an entry; a word no form files yields
nothing, so an unknown declaration is shown without a mark.

`written` returns the declaration as its source opens it: its word, its name, and its type. A
derivation's signature already carries its word and is returned as written.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `DeclarationKind` | closed kind | the eight kinds a module declares |
| `Form` | record | word, group title, group anchor, and mark of a kind |
| `FORMS` | const | one form per kind, in page order |
| `formOf` | function | the form of an entry, when its word is filed |
| `written` | function | the declaration's source line |

## Invariants

- Each kind has exactly one form, and each mark is a single letter.
- Group anchors are unique within a page.

## Grill Log

- **Q:** Derive the letter from the kind's name at run time? **A:** No. _Rationale:_ the letters are
  part of the page's visual language and are fixed in one table. _Rejected:_ computed initials.

Resolved Grill Log: one const form table keyed by the declaration kind drives the group headings, the
anchors, and the letter marks.

## Referenced by

[[website View LibraryNav]] · [[website View Documentation]] · [[website Domain Entry]] · [[website Domain Library]] · [[src/website/_MOC|Website source]]
