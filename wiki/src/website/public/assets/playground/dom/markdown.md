---
type: module
path: "@root/website/public/assets/playground/dom/markdown.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, dom, markdown]
aliases: [Playground Markdown Nodes]
---

# Playground Markdown Nodes

## Purpose and interface

- `markdownNodes(text)`: converts the Markdown the language server writes into page nodes. Supports fenced code,
  paragraphs, `inline code`, `*emphasis*`, and `**strong**`.
- `documentationText(value)`: the documentation text of a protocol value, which is either a string or an object with
  a `value` string; any other shape yields an empty string.

## Algorithm

The text is split on fence markers, and odd pieces are code blocks. Code blocks are painted with the syntax colouring
module and set as HTML; that is the only place HTML is assigned, and the painter escapes what it writes. Other
pieces are split into paragraphs, and emphasis is located before inline code, so emphasis may hold code. An
emphasis match is discarded when an odd number of backticks remains in a piece, which means an asterisk pair crossed a
code span.

## Negative Logic (Prohibited Paths)

- Only painted code is assigned as HTML. Paragraph and inline text enter the page as text nodes.
- Emphasis is not applied across a code span; the piece is rendered as plain inline text instead.

## Grill Log

- **Q:** Why is emphasis matched before inline code? **A:** The example `*function in `Main`*` has code inside
  emphasis; splitting code first would break the emphasis around it.
- **Q:** Why discard emphasis when backticks are unbalanced? **A:** An asterisk in one code span and another in a
  later span pair up across the spans; the odd count shows that, and the text is then left unemphasised.

## Referenced by

website/public/assets/playground/dom/nodes · website/public/assets/playground/text/syntax
