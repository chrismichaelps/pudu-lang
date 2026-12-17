---
type: module
path: "@root/test/lsp-robustness.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, lsp, robustness]
aliases: [LSP Robustness Script]
---

# LSP Robustness Script

## Purpose and interface

Checks that the language server keeps a session alive through traffic an editor really sends. Usage: `node test/lsp-robustness.mjs <path-to-pudu>`.

Each case starts a session, sends `initialize`, one unusual middle message, then `shutdown` and `exit`. A session that survives answers both requests. The unusual messages include:

- a client's reply to a server request, with and without an error
- a frame carrying an empty object

Two cases are the exception: they are expected to end the session, and the script checks for that end rather than for survival.

## Grill Log

- **Q:** Why was a session that could not decode a message a defect? **A:** The server used to stop with a success status, so an editor saw a clean shutdown instead of a fault. The fix is to keep answering, and the script checks that behaviour directly.
- **Q:** Why do two cases require the session to end? **A:** Some traffic cannot be recovered from, such as a message that breaks framing. Requiring survival there would hide a real protocol failure.

## Referenced by

[[00-INDEX]]
