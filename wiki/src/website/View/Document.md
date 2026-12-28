---
type: module
path: "@root/website/src/View/Document.pudu"
fidelity: Active
tags: [website, view, documents]
aliases: [website View Document]
---
# Website Document View

Renders the published documents from their repository Markdown: Code of Conduct, Contributing, Security, Privacy and Brand.
`page` returns nothing for a slug it does not publish, or when the document is missing from the loaded set.

Each page opens with the Stage banner carrying the document's title and a fixed lead sentence. The lead is curated here, because
a summary taken from the Markdown can wrap across lines. When the document carries a summary, the page's description uses it
instead. The body opens with a line that names the repository file and says that changing it changes the page. The page loads the
copy script for its code blocks, and the article follows at the shared prose width.

The community page is not one of these documents. It is a view, [[website View Community]].

## Interface

| Item | Purpose |
| --- | --- |
| `page` | the document page for a slug, or nothing when the slug is not published |

## Invariants

- The repository file is the only text source; the view writes no policy copy of its own.
- Only the slugs in the published table render; any other slug returns nothing.
- The source link is a constant prefix plus the file's own path.

## Grill Log

- **Q:** Copy the policies into the view? **A:** No; render the source documents. _Rationale:_ the repository document remains the one text maintainers edit and review.
- **Q:** Show channel cards on a document? **A:** No. The channels are shown in the footer and on the community page; a policy page carries the policy and nothing else.

Resolved Grill Log: every document shows its title, one lead, the repository link and its body, and nothing else.

## Referenced by

[[website Constants]] · [[website View Layout]] · [[website View Banner]] · [[website View Community]] · [[src/website/_MOC|Website source]]
