---
type: module
path: "@root/website/public/assets/playground/features/examples.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features]
aliases: [Playground Examples]
---

# Playground Examples

## Purpose and interface

- `bindExamples({ form, picker, resetLink, editor, signal, onReplaced })`: binds the example picker and the reset link.
  Returns `{ changed }`, which re-evaluates whether the reset link is enabled.

Choosing an example fetches its page, reads the program from that page's hidden source field, and replaces the editor's
text. The page title follows the example, and the address bar is pushed so Back returns to the previous example. Reset
restores the program the page opened with. Either action asks for confirmation when the editor has changed.

## Algorithm

The program is read from the example's own page, which is where the server keeps it. A new request cancels an earlier one
still loading. Where the example cannot be loaded in place, the browser is sent to its address instead. Going back in the
history reopens the example named in the history state, or reloads the page when the state holds no example.

## Negative Logic (Prohibited Paths)

- No example replaces the program without confirmation when the editor holds a change.
- A failure to load in place does not leave the picker showing the wrong example; the browser navigates to the address.

## Grill Log

- **Q:** Why read the program from the example's page rather than from a bundled list? **A:** The server holds the example
  files; reading them from their page keeps one copy of each example.
- **Q:** Why is the reset link a disabled state rather than hidden? **A:** The reader can see it exists and that there is
  nothing to reset, which is clearer than the link disappearing.

## Referenced by

website/public/assets/playground/net/request · website/public/assets/playground/config/messages
