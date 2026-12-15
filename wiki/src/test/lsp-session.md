---
type: module
path: "@root/test/lsp-session.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, lsp, session]
aliases: [LSP Session Script]
---

# LSP Session Script

## Purpose and interface

Drives a real language server session and checks what an editor relies on. Usage: `node test/lsp-session.mjs <path-to-pudu>`.

The script starts the server as a child process, opens an in-memory document named under a fixed file URI, and exchanges framed messages over standard input and output. It also opens a second fixture from the tooling fixtures directory. The checks go beyond the announced capabilities: replies must carry correct framing and be useful, and diagnostics must be published.

## Grill Log

- **Q:** Why is this check not limited to the `initialize` answer? **A:** An announcement of hover support does not show that hover returns anything. The earlier CI check passed a server that answered with no content, so the script asks for real results.
- **Q:** Why is the document given a URI that need not exist? **A:** The server is told the text and its name and never reads the file from disk, so the session can run anywhere with the same result.

## Referenced by

[[00-INDEX]]
