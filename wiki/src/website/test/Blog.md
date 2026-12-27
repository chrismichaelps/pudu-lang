---
type: module
path: "@root/website/src/Test/Blog.pudu"
fidelity: Active
tags: [website, tests, blog]
aliases: [website blog suite]
---
# Website Blog Suite

Checks the blog. The fixtures are three posts built in memory, dated `2026-10-05`, `2026-12-05` and `2026-12-17`,
filed under `releases`, `news` and `releases`. Each fixture is given the article a published file would have, so the
blog is built through the same `among` as the site.

The suite checks that:

- the posts come newest first, a category holds only its own posts, and the newest post of each category is offered once;
- "Read next" begins in the same category and leaves out the post itself;
- every category has a label, a sentence, and a slug that maps back to its kind;
- a date reads as `December 5, 2026` and feeds as `05 Dec 2026 00:00:00 GMT`, and a month outside 1 to 12 or a day outside 1 to 31 is refused;
- a post with no date, with an unknown category, or with no cover is refused, and the refusal names the file and the entry;
- the front lists every post and marks the "All" tab, a category's page marks its own tab and leaves the others out,
  an empty category says it has nothing, and a category the blog does not have has no page;
- a post shows its escaped title, its date in a `time` element, "Read next", and its `BlogPosting` data, and a post that
  does not exist has no page;
- the feed parses as XML, holds one item per post, escapes its summary, and links each item to its post.

The last check reads the repository's own posts through `Blog.read("website/blog")`. It requires them to be complete
and to be in the order of their dates, so a post committed out of date order fails this suite.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `main` | function | runs the suite and reports its failures |

## Invariants

- The suite builds its fixtures in code, so each refusal names the one entry it breaks.
- The repository check runs on the same files the site loads at start-up.

## Grill Log

- **Q:** Read fixtures from files for the refusals? **A:** No. A fixture built in code breaks one entry on purpose, so the failing check names that entry and nothing else.
- **Q:** Check the repository's posts as well? **A:** Yes. A post with a bad header, or one out of date order, must fail here rather than at the next start-up.

Resolved Grill Log: the suite builds each refusal in code and checks the repository's own posts, so a broken post fails this suite before the site starts.
- **Q:** Why does a failed preparation answer `-1`? **A:** `pudu test` reads a positive answer as the number of checks that held, so any positive status would report a suite that checked nothing as passing.

## Referenced by

[[website Service Blog]] · [[website Service Feed]] · [[website View Blog]] · [[src/website/_MOC|Website source]]
