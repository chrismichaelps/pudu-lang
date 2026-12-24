---
type: module
path: "@root/website/public/assets/finder"
fidelity: Active
tags: [website, frontend, search, worker]
aliases: [website public finder]
---
# Website Public Finder

The search dialog's script, in `public/assets/finder/`: `main.js`, `worker.js`, `program.js` and `constants.js`.
`main.js` opens the dialog of [[website View Finder]] on `/`, on Cmd+K or Ctrl+K at any time, and on `/` when no text field has focus,
reads the reader's query, and sends it to a worker. The worker runs [[website Browser]] over the compact index.
Its answer is the markup of [[website View Suggest]], which `main.js` writes into the dialog's list.

The layers are fixed. `constants.js` holds the key bindings, the message names and the option limit, and imports
nothing. `program.js` runs the search program, compiled from Pudu, for one question, and gives each question its own
instance so its memory is released once the answer is read. `worker.js` loads that program once and answers one
query per message. `main.js` owns the dialog's behaviour: opening, closing, focus, and the arrow-key walk through
the listbox. The dialog never runs a query itself; it posts the query and writes the reply.

Without script the dialog is not shown and the masthead's link goes to `/search`, so the page is complete with
script disabled.

## Invariants

- The worker is created once per page and reused for each query.
- The worker sends back markup only; it never sends a query, a reader identifier, or a request.
- A key press with Cmd, Ctrl or Alt held does not open the dialog through the `/` key.

## Grill Log

- **Q:** Run the query on the main thread? **A:** No. _Rationale:_ a worker keeps typing responsive while the
  index is scanned. _Rejected:_ a synchronous scan in the page's event loop.
- **Q:** Send every keystroke as a fresh worker? **A:** No. _Rationale:_ creating a worker costs more than a
  query; one worker answers each message. _Rejected:_ a worker per keystroke.

Resolved Grill Log: the dialog script is four layers, the worker runs the browser program once per page, and the
dialog opens from the `/` key or the Cmd or Ctrl and K chord.

## Referenced by

[[website View Finder]] · [[website Browser]] · [[website View Suggest]] · [[src/website/_MOC|Website source]]
