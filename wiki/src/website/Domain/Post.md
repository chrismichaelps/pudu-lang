---
type: module
path: "@root/website/src/Domain/Post.pudu"
fidelity: Active
tags: [website, domain, blog]
aliases: [website Domain Post]
---
# Website Domain Post

The blog's vocabulary. A post is the article published from its Markdown file, with four more facts beside
it: the category it is filed under, the day it was published, the few words on its cover, and how long it
takes to read. The page, the feed and the sitemap all read the same `Post` value.

`CategoryKind` is closed, with four members: `News`, `Releases`, `Multiplatform` and `Ecosystem`. Each kind has a
`Category` record: a slug, which a post's header and an address both use; a label, which a page shows; and a
sentence saying what is filed under it. `describe` answers the record from a const map keyed by the kind.
`categoryOf` answers the kind for a slug from a second const map, built from the first, so the two directions
cannot disagree. A slug that names no category answers nothing.

Dates are written `2026-12-17`. `isDate` accepts only that shape, a month from 1 to 12 and a day from 1 to 31.
`written` gives the reader's form, `December 17, 2026`. `stamped` gives the form an RSS item carries,
`17 Dec 2026 00:00:00 GMT`, with a day below ten padded to two digits. A date that is not in the shape comes
back unchanged, but the blog service refuses such a date before any page is built.

Addresses: `PATH` is `/blog`, `categoryPath` is `/blog/category/` and the category's slug, and `path` is a slash
and the article's address.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `CategoryKind` | closed kind | `News`, `Releases`, `Multiplatform` or `Ecosystem` |
| `Category` | record | a category's slug, label and sentence |
| `Post` | record | the article, its category, date, cover words and reading minutes |
| `PATH` | const | the address of the blog |
| `CATEGORIES` | const | every category, in the order the blog offers them |
| `describe` | function | the record of a category |
| `categoryOf` | function | the category a slug names, when there is one |
| `categoryPath` | function | the address of a category's page |
| `path` | function | the address of a post |
| `isDate` | function | whether a text is a date in the blog's shape |
| `written` | function | a date as a reader sees it |
| `stamped` | function | a date as a feed carries it |

## Invariants

- Each category slug is unique, and `categoryOf` inverts `describe` for every kind.
- `CATEGORIES` lists every kind once.
- The date functions read only the `YYYY-MM-DD` shape and never a time of day.

## Grill Log

- **Q:** Store posts in a database? **A:** No. Posts are Markdown files whose header holds the date, category and cover, because the site has no database. The header stays under the same review as the words.
- **Q:** Put the category in the file name? **A:** No. The category is a header entry, so a post can be filed under another category without renaming its file or changing its address.
- **Q:** How is the category kind dispatched? **A:** Through const tables keyed by the kind. `describe` and `categoryOf` read a const map and no branch chain names the kinds.
- **Q:** Why keep the date as text? **A:** The header is written by hand, and the pages and feed need only the day. The text is checked and formatted, never converted to a time value.

Resolved Grill Log: a post is its article plus four facts; the category is read from a const table, and the date is checked and written, never converted.

## Referenced by

[[website Service Blog]] · [[website Service Feed]] · [[website View Blog]] · [[website View Posts]] · [[website Seo]] · [[website Web Routes]] · [[src/website/_MOC|Website source]]
