---
type: module
path: "@root/website/src/View/Community.pudu"
fidelity: Active
tags: [website, view, community]
aliases: [website View Community]
---
# Website View Community

The community page at `/community`. It is a view, not a published document: its content is cards and bands, which
a Markdown body cannot express, so its layout is written here. It loads the `Community` sheet, which joins
`community.css` and the `puda` layer.

The page holds six parts, in order:

- **Hero.** The heading "Get involved in the community", a lead sentence, and the logo mark from [[website Art Mark]].
- **Keep in touch.** The channel cards of [[website View Channels]], and links to the code of conduct, the security
  policy and the brand assets.
- **Take part.** Three cards: report what went wrong, send a change, and publish a package. Each card links to the
  place where the action starts.
- **What helps most right now.** Four requests, each a line of its own.
- **PUDA.** The panel of [[website View Puda]] in a section of the page width.
- **Help us improve.** A band that opens the repository's discussions.

Every item is a constant list in this module, so no request value reaches the page.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `DISCUSSIONS_URL` | const | the repository's discussions |
| `Part` | record | a way to take part: title, text, path and action |
| `PARTS` | const | the three ways to take part |
| `WANTED` | const | the four requests |
| `page` | function | the community page for a site URL |

## Invariants

- Every link target is a constant or a path of this site; no request value is a link target.
- The page holds no script.
- The channel cards are the same cards the footer's channel row draws from the same list.

## Grill Log

- **Q:** Keep the community page as a published Markdown document? **A:** No. The page is cards and bands, and a Markdown body cannot express that layout. The published documents are those whose text is the page.
- **Q:** Show the PUDA panel on the community page? **A:** Yes. The community page is where readers meet the people who build with Pudu, and PUDA is one of the libraries built on it.
- **Q:** Keep the Pudu mark on this page? **A:** Yes, in the hero, where the page's heading sits beside it.

Resolved Grill Log: the community page is a view of constant lists, built beside the channel cards it shares with the footer.

## Referenced by

[[website Web Routes]] · [[website App Static]] · [[website View Channels]] · [[website View Puda]] · [[website View Document]] · [[website Service Assets]] · [[src/website/_MOC|Website source]]
