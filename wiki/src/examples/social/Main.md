---
type: module
path: "@root/examples/social/Main.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Http]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, routing]
aliases: [Social Main]
---

# Social Main

## Purpose and interface

Entry module for the social example. `main` opens an in-memory SQLite database, applies the schema through
`Db.Schema`, seeds a short conversation, and listens on `127.0.0.1` at the port given as the first argument
(default 8080). `routes` maps page and JSON addresses to handlers in `Web.Feed` and `Api.Feed`. Pages cover the
feed, a single post, publishing, replying, approving, withdrawing, and retracting posts and replies. The request
budget for `Server.run` is 100000. Routes take a reader's name through query or form fields.

## Grill Log

- **Q:** Why must the example work without script in the browser? **A:** Every action is a form POST answered
  with a redirect, so the example can be exercised with `curl` and works with scripts disabled.
- **Q:** Why does the file hold no logic? **A:** It names which address reaches which function. Meaning lives in
  `Service`, storage in `Db`, and presentation in `View`.

## Referenced by

examples/README · Web.Feed · Api.Feed · [[Schema]]
