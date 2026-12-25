---
type: module
path: "@root/website/src/Service/Blog.pudu"
fidelity: Active
tags: [website, service, blog]
aliases: [website Service Blog]
---
# Website Service Blog

The posts of the blog. A post is a Markdown file in `website/blog/`, or in the directory `PUDU_BLOG_PATH` names.
`read` loads the files through [[website Service Folder]], and each file's address is `blog/` and its slug.

`among` turns the loaded files into `Post` values. It reads each file's header with the front-matter splitter of
the Markdown package and requires three entries: `date`, `category` and `cover`. The date must pass
`Posts.isDate`, the category slug must name a category, and the article published from the file, found by its
address, must exist. A post's reading time is one minute plus one for every 200 words of its body, and never less
than one.

The order of the blog is the reverse of the file order. The number that opens each file name orders the posts, and
the repository test checks that the dates of the repository's posts agree with that order, so the highest-numbered
file is the newest post and comes first.

The queries are: `find`, which answers the post at a slug; `filed`, which answers the posts of one category, or
every post when no category is given; `newest`, which answers the first post of each category in blog order and
feeds the home page; `after`, which answers up to a count of other posts, beginning with those in the same
category, for the "Read next" block; and `paths`, which lists the addresses for the sitemap and the prerender.

A header with a missing entry, a date in the wrong shape, an unknown category, or a file that was not published
returns `PostInvalid` and names the file, so the site does not start. An unreadable or empty directory returns
`PostsUnreadable`.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `Blog` | record | the posts, newest first |
| `read` | function | the post files of a directory, as sources |
| `among` | function | the blog built from the sources and their published articles |
| `find` | function | the post at a slug |
| `filed` | function | the posts of a category, or of every category |
| `newest` | function | the newest post of each category |
| `after` | function | up to a count of other posts to read next |
| `paths` | function | the addresses of every post |

## Invariants

- A post's article address is `blog/` and its slug; `find` answers nothing for any other address.
- `among` refuses the whole blog for one bad post. No partial blog is returned.
- `after` never returns the post it is asked from.
- `newest` answers at most one post per category.

## Grill Log

- **Q:** Why a header on each file and not a database? **A:** The site has no database. A header keeps the date, category and cover beside the words, under the same review as every other file in the repository.
- **Q:** Why does the file number order the posts? **A:** The number is left out of the address, so a post can be reordered by renaming its file without changing its link.
- **Q:** Why does an incomplete header stop the site? **A:** A post without a date or a category has no correct place to appear. Failing at start-up names the file before any reader is served.
- **Q:** Why does "Read next" begin in the same category? **A:** A reader who finished one post is most likely to want the next post in that category. The newest of the other categories fill any remaining places.

Resolved Grill Log: a post is a file whose header names its day, category and cover. The order and addresses come from the file name, and a file that breaks the header rules stops the site from starting.

## Referenced by

[[website Site]] · [[website Service Folder]] · [[website Service Feed]] · [[website View Blog]] · [[website View Home]] · [[website Seo]] · [[website Error]] · [[website blog suite]] · [[src/website/_MOC|Website source]]
