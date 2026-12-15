---
type: module
path: "@root/examples/fullstack/View/Board.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Html]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, fullstack, view]
aliases: [View Board]
---

# View Board

## Purpose and interface

Server-rendered page for the task-board example, built with `Std.Html.Build`. `page` takes a `Queries.Board`
and returns the full document as a string. The page has three count figures, an add form, a list of tasks with a
toggle and a delete button on each, and an empty-state message. Each action is a one-button POST form. `stylesheet`
returns the CSS as a string, with light and dark colour variables under `prefers-color-scheme`. Values taken from
the database, including task titles, pass through the builder's text escaping.

## Grill Log

- **Q:** Why are the forms POST and not script-driven? **A:** Each write answers with a redirect, so a reload
  reads the board again and does not repeat the write.
- **Q:** Why are the counts drawn from the board record and not counted here? **A:** The record already carries
  them, so the view only arranges what it was given.

## Referenced by

[[Web Tasks]] · [[Service Queries]] · [[Main]]
