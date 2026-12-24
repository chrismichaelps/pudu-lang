---
type: module
path: "@root/website/src/View/Document.pudu"
fidelity: Active
tags: [website, view, documents]
aliases: [website View Document]
---
# Website Document View

Renders the published documents from their repository Markdown: Code of Conduct, Contributing, Security,
Community, Privacy and Brand. `page` returns nothing for a slug it does not publish, or when the document is
missing from the loaded set.

Each page opens with the Stage banner carrying the document's title and a fixed lead sentence. The lead is
curated here, because a summary taken from the Markdown can wrap across lines. When the document carries a
summary, the page's description uses it instead.

The body opens with a line that names the repository file and says that changing it changes the page. The
Community page also shows the project channel cards from [[website View Channels]]. The cards run the full
page width above the article, outside its measure; the article itself follows at the shared prose width. The
page loads the copy script for its code blocks.

## Interface

| Item | Purpose |
| --- | --- |
| `page` | the document page for a slug, or nothing when the slug is not published |

## Invariants

- The repository file is the only text source; the view writes no policy copy of its own.
- Only the slugs in the published table render; any other slug returns nothing.
- The source link is a constant prefix plus the file's own path.

## Grill Log

- **Q:** Copy the policies into the view? **A:** No; render the source documents. _Rationale:_ the
  repository document remains the one text maintainers edit and review.
- **Q:** Should the channel cards sit inside the article's measure? **A:** No; they run the full page width above the article, and the prose stays at the shared measure. _Rationale:_ the cards are a row of links, which need the room the measure would cut.
- **Q:** Show the channel cards on every document? **A:** No, only on Community. _Rationale:_ the channels
  answer the question that page asks; the others have no use for them. _Rejected:_ cards on every page.

Resolved Grill Log: every document shows its title, one lead, the repository link and its body; only the
Community document adds the channel cards.

## Referenced by

[[website Constants]] · [[website View Layout]] · [[website View Banner]] · [[website View Channels]] · [[src/website/_MOC|Website source]]
