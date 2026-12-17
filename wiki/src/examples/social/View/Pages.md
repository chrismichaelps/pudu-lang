---
type: module
path: "@root/examples/social/View/Pages.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Html]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, view]
aliases: [Social Pages]
---

# Social Pages

## Purpose and interface

Server-rendered pages for the social example, built with `Std.Html.Build`. `feed` renders the front page with
totals, a complaint line, a composer, and posts. `thread` renders one post with its replies, approvers, and a
reply form. `missing` renders a not-found page. Each action is a one-button POST form that carries the reader's
name. The approve button shows withdraw once the reader has approved and approve otherwise. Times render as
"just now", minutes, or hours. Page text is escaped by the builder, so user content is shown as text.

## Grill Log

- **Q:** Why is the reader's name carried in every form rather than a session? **A:** The example has no
  accounts. The file's own comment states that this is the one place it does not pretend otherwise.
- **Q:** Why is there one approve button that switches its action? **A:** The page knows the current state, so
  one button cannot be pressed in the wrong direction.

## Referenced by

Web.Feed · [[Service Queries]] · [[Main]]
