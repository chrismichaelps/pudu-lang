---
type: module
path: "@root/website/src/View/Blog.pudu"
fidelity: Active
tags: [website, view, blog]
aliases: [website View Blog]
---
# Website View Blog

The pages of the blog: a listing for the front and for each category, and one page for each post.

`index(siteUrl, blog, slug)` answers the listing. An empty slug is the front, which lists every post. A slug that names
a category answers that category's listing. A slug that names no category has no page, so `index` answers nothing.
`page(siteUrl, blog, slug)` answers a post's page, or nothing when no post has that slug.

The listing opens with a dark opening holding the title and a sentence: the blog's description on the front, the
category's sentence on a category. A tab bar follows, with "All" and one tab for each category. The tab bar sticks
to the top of the window, and the current tab carries `aria-current="page"`. The posts come next. The first is the leading
post, drawn across the page with its cover, title, summary, date and reading time. The rest are cards in a grid. The
grid ends with an aside headed "Never miss a post", which links to the account on X and to the RSS feed. With no
posts, the listing says "Nothing has been published here yet."

A post's page carries the `BlogPosting` data of [[website Seo]] and loads the `Blog` sheet, the contents script and
the copy script. Its opening holds the category chip, the title and the date, and the tab bar keeps the post's
category current. The body is the article's HTML, with the same contents as a docs chapter: folded above the body
on a narrow screen, and beside the body on a wide one. A link at the foot of the body edits the post's Markdown on
GitHub. Below the body, "Read next" offers up to three posts from [[website Service Blog]].

The blog carries no email signup. The follow block links to X and to the feed, the two channels the site can keep
running without a mail service.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `NEXT_SHOWN` | const | how many posts are offered after a post |
| `index` | function | the listing for the front or a category, or nothing for an unknown category |
| `page` | function | a post's page, or nothing for an unknown post |

## Invariants

- Every listing and post page loads the `Blog` sheet.
- The tab bar marks exactly one tab as current on every page of the blog.
- A post's "Read next" never includes the post itself.
- The post page's contents and body come from the article, not from the request.

## Grill Log

- **Q:** Offer an email subscription? **A:** No. Nothing in this site can send mail. The blog offers a link to X and an RSS feed instead.
- **Q:** Keep the category tabs on a post? **A:** Yes. The reader came from a category, and the tab shows where the post is filed and leads back to the category.
- **Q:** Give an unknown category a page? **A:** No. A page for a category the blog does not have would be an empty address that a search engine could index. It answers nothing, as an unknown post does.
- **Q:** Show the contents of a post above the body on a narrow screen? **A:** Yes, folded, as on a docs chapter. The list stays reachable without a script, and the text stays first.

Resolved Grill Log: one listing serves the front and each category, one page serves each post, and the follow block names the channels the site can keep running.

## Referenced by

[[website Web Routes]] · [[website App Static]] · [[website Service Blog]] · [[website View Posts]] · [[website View Contents]] · [[website Seo]] · [[website blog suite]] · [[src/website/_MOC|Website source]]
