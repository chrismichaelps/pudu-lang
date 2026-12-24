---
type: module
path: "@root/website/src/View/Dynamic.pudu"
fidelity: Active
tags: [website, view, search, serverless]
aliases: [website View Dynamic]
---
# Website Dynamic View

Renders ranked search results and the no-index missing page. Both open with the shared page banner
([[website View Banner]]); the missing page's banner describes any unmatched route as a missing page.

The search form sits inside its banner and the filter help follows it. Results and suggestions come from
the same ranking and the same markup as [[website View Suggest]], so the page and the dialog agree on
every query. Static routes delegate these two views here, allowing the serverless graph to import no guide,
module-index, donation, about, sitemap, or binary-asset rendering code.

Resolved Grill Log: moving shared views narrows dependencies without creating alternate HTML. Search
rows retain canonical symbol links and hostile query text remains escaped by the HTML builder.
The result bound keeps every declaration in the largest current standard module visible while still
placing a hard ceiling on response size.
The page states the closed filter vocabulary and the `name :: type` form beside the results so the
query language is discoverable without separate instructions.
A result's summary renders through [[website View MarkdownInline]], as the symbol page does, so a
code span in a doc comment reads as code in search results too.

`invalid` is the no-index `400` page naming each refused field without echoing what was sent, and
`failed` the `500` page that names nothing of how the site failed. Both are answered through
[[website Web Answers]].

## Grill Log

- **Q:** Can a hostile search query inject markup? **A:** No; the query text is escaped by the HTML builder, and the invalid page names refused fields without echoing what was sent.
- **Q:** Is the result list bounded? **A:** Yes; the bound keeps every declaration in the largest standard module visible while placing a ceiling on response size.

## Referenced by

[[website Site]] · [[website View Suggest]] · [[website View Banner]]
