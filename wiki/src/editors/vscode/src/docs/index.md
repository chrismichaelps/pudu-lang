---
type: module
path: "@root/editors/vscode/src/docs/index.js"
fidelity: Active
tags: [editor, vscode, docs, hover, completion, signature-help]
aliases: [VS Code Doc Layout]
---
# VS Code Doc Layout

The language client middleware that lays out documentation before the editor renders it. The
server sends each doc comment line on its own line, and markdown folds single line breaks into
spaces, so tag lines would otherwise run together as one paragraph. This module rewrites those
paragraphs into sections: a list of parameters, a line for each return, a fenced example. The
layout lives in the client, so it ships with the extension and needs no new compiler release.

The module is a folder, `editors/vscode/src/docs/`, of five files. This page covers `index.js`,
the entry point that [[VS Code Extension]] loads with `require("./docs")`. The other four are
[[VS Code Doc Tags]], [[VS Code Doc Inline]], [[VS Code Doc Parse]], and [[VS Code Doc Render]].

## Purpose

Show the doc comment tags of a declaration as readable sections on every surface that displays
documentation: hover, completion items, and signature help.

## Interface

Exports: `docMiddleware`, `formatDocText`.

`docMiddleware` is installed by [[VS Code Extension]] as the language client's `middleware`. It
wraps four requests:

| Request | Rewrites |
| --- | --- |
| `provideHover` | every string or markdown entry of `contents` |
| `provideCompletionItem` | the `documentation` of each item, from an array or an `items` list |
| `resolveCompletionItem` | the `documentation` of the resolved item |
| `provideSignatureHelp` | each signature's documentation, and each parameter's `@param` text |

`formatDocText(text)` is the single text rewrite that every surface uses. It takes the text of one
documentation string and returns the laid-out text.

### Sections

The layout of each section comes from the tag table in [[VS Code Doc Tags]]. The sections render in
one fixed order, and a section appears only when a tag of its kind is present. A tag name outside
the table renders after the sections as `**@name** text`.

### Signature help

`formatSignatureHelp` gives each parameter documentation from the `@param` tags of its signature:

- Each parameter's name is read from its label. A label given as a range is cut from the signature
  label, and the name is the text before the first colon.
- If any parameter label names a parameter, each parameter takes the `@param` whose subject equals
  its name. A parameter without a match gets no documentation.
- If no label names a parameter, the `@param` tags are matched by position, but only when their
  count equals the parameter count. The matching is done by [[VS Code Doc Render]] through
  `parameterTexts`.
- A parameter that already carries documentation keeps it. The signature's own documentation is
  then formatted with `formatDocText`.

### Markdown values

`formatMarkdown` keeps the markdown flags of a `MarkdownString` (theme icons, trust, HTML support,
base URI) when it builds the rewritten value. A string is rewritten as text. Values of other shapes
are returned as they arrived.

## Algorithm

`formatDocText(text)`:

1. A value that is not a string, or that contains no `@` at all, is returned unchanged.
2. The text is split into lines and grouped into paragraphs separated by blank lines. A line that
   opens or closes a code fence (a line starting with three backticks, after optional spaces)
   flushes the current paragraph and toggles the fence state. Lines inside a fence are copied
   through unchanged.
3. A paragraph is rewritten by `renderDoc` from [[VS Code Doc Render]] only when it is a doc block:
   some line opens a tag, as decided by `opensTag` in [[VS Code Doc Parse]], or its first line is a
   role header. Any other paragraph is copied back as it was.
4. Blank lines are copied through, so paragraph breaks in the source remain.

The surfaces each call the same function: `formatHover` maps the contents of a hover,
`formatCompletions` and `formatCompletionItem` map completion documentation (both the list and the
resolve request), and `formatSignatureHelp` maps the signatures. Each returns the value it was
given when the shape is unexpected, so a missing field never breaks the editor's response.

## Prohibited Paths

- Never rewrite text inside a code fence. A `@param` line in an example is code, not a tag.
- Never touch a paragraph with no tag and no role header. Prose that merely contains an `@`, such
  as an address, is returned exactly as sent.
- Never assign a parameter's `@param` text by position when some label names a parameter. A
  positional guess under named labels could attach text to the wrong parameter.
- Never require a compiler release. The layout is client-side code; the server sends the same text
  it always did.
- Never change what the server sends. The module only rewrites the value the middleware receives.

## Grill Log

- **Q:** Why split the folder by layer, and what may each file import? **A:** The dependencies
  point one way, so a change in a lower layer reaches only the layers above it. `tags.js` and
  `inline.js` import nothing. `parse.js` depends on `tags.js`. `render.js` depends on `parse.js`,
  `inline.js`, and `tags.js`, and `index.js` depends on `render.js` and `parse.js`. A change to the
  way a link renders touches `inline.js` alone, and the table can be read without reading any logic.
- **Q:** Why do the rewrite in the extension rather than in the language server? **A:** The
  extension ships on its own schedule, so a layout change needs no compiler release. The server
  already sends each doc line on its own line, so the client has everything it needs.
- **Q:** Why match parameters by position only when no label names one and the counts agree?
  **A:** A name match is authoritative, so it always wins. Position is a guess, and it is only
  safe when every parameter is accounted for on both sides. When the counts differ, no parameter
  receives text rather than the wrong one.

## Referenced by

[[VS Code Extension]] · [[VS Code Doc Tags]] · [[VS Code Doc Inline]] · [[VS Code Doc Parse]] ·
[[VS Code Doc Render]] · [[VS Code Doc Layout Tests]] · [[src/_MOC]]
