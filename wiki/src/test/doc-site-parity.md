---
type: module
path: "@root/test/doc-site-parity.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, docs, site, parity]
aliases: [Doc Site Parity Script]
---

# Doc Site Parity Script

## Purpose and interface

Checks the generated documentation site's embedded search index against its client program. The script reads the rendered HTML from standard input and:

- locates the embedded JSON index and the client script by their markers, and fails if either is missing
- parses the index and adds deliberately incomplete and signature-bearing entries to it, so the client is exercised on shapes the real index may not yet contain

Usage: piped HTML to `node test/doc-site-parity.mjs`.

## Grill Log

- **Q:** Why are synthetic entries added to the real index? **A:** The shapes that matter, a missing signature and a function with a structured shape, must be rendered by the client. Adding them here tests the client's handling without waiting for the library to contain such a declaration.

## Referenced by

[[00-INDEX]]
