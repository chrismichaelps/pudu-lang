---
type: module
path: "@root/examples/web/EnterpriseSsr.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Html]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, web, ssr, streaming]
aliases: [Enterprise SSR]
---

# Enterprise SSR

## Purpose and interface

Server-side rendering example for a streamed page. `renderEarlyHead` builds the document head with inline critical
CSS, a meta description and a preload, and enforces a 14000-byte budget. `renderProductIsland` builds a visible-
hydrated inventory island with a server-action form that works without script. `assemblePageStream` inspects the
client network hints, produces the head, a header, a suspense fallback and resolution pair, the island, the
runtime script under a nonce, and the closing tag, then coalesces the body fragments to a 1460-byte segment size.
`main` runs the assembly with two sample headers and prints the number of chunks.

## Grill Log

- **Q:** Why is the head capped at 14000 bytes? **A:** It must fit within the first round trip's congestion
  window, so `enforceInitcwndBudget` refuses a head that would spill into a second.
- **Q:** Why is the island hydrated when visible rather than on load? **A:** The widget is usually below the fold,
  and hydrating it at load spends the first second on content the reader has not reached.

## Referenced by

examples/README · [[Std Html]]
