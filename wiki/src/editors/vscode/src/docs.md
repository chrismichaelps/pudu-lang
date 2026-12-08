---
type: module
path: "@root/editors/vscode/src/docs.js"
fidelity: Active
tags: [editor, vscode, docs, hover, completion, signature-help]
aliases: [VS Code Doc Layout]
---
# VS Code Doc Layout

The language client middleware that lays out documentation before the editor renders it. The
server sends each doc comment line on its own line, and markdown folds single line breaks into
spaces, so `@param` lines would otherwise run together as one paragraph. This module rewrites
those paragraphs into sections: a list of parameters, a line for each return, a fenced example.
The layout lives in the client, so it ships with the extension and needs no new compiler release.

## Purpose

Show the doc comment tags of a declaration as readable sections on every surface that displays
documentation: hover, completion items, and signature help.

## Interface

`docMiddleware` is installed by [[VS Code Extension]] as the language client's `middleware`. It
wraps four requests:

| Request | Rewrites |
| --- | --- |
| `provideHover` | every string or markdown entry of `contents` |
| `provideCompletionItem` | the `documentation` of each item, from an array or an `items` list |
| `resolveCompletionItem` | the `documentation` of the resolved item |
| `provideSignatureHelp` | each signature's documentation, and each parameter's `@param` text |

Exports: `docMiddleware`, `formatDocText`, `parseDoc`, `renderDoc`.

### Tag sections

Sections always appear in this fixed order. A section is omitted when no tag of its kind is present.

| Tag | Heading | Layout |
| --- | --- | --- |
| `param` | Parameters | list |
| `typeParam` | Type parameters | list |
| `field` | Fields | list |
| `returns` | Returns | prose, on the heading line |
| `throws` | Throws | list |
| `example` | Example | fenced `pudu` block |
| `see` | See | list |

Tags `param`, `field`, `throws` and `typeParam` take a subject: the first word after the tag. A
list item reads `` - `subject` — text ``. Continuation lines (lines after a tag line that do not
open a tag) join the open tag with single spaces, after trimming each line. The exception is
`example`, whose lines are kept as written, so code layout survives.

A tag name not in the table renders as `**@name** subject text`, so an unknown tag is kept
rather than dropped.

### Role header

When the first line of a block has the form `@Upper.Dotted — text` (an em dash, then text), the
text becomes the block's summary line, placed ahead of the sections. The role header itself is
not shown.

## Algorithm

`formatDocText(text)` works on the text of one documentation string:

1. A value that is not a string, or contains no `@` at all, is returned unchanged.
2. The text is split into lines and grouped into paragraphs separated by blank lines. A line that
   opens or closes a code fence (a line starting with three backticks, after optional spaces)
   flushes the current paragraph and toggles the fence state. Lines inside a fence are copied
   through unchanged.
3. A paragraph is rewritten by `renderDoc` only when it is a doc block: some line opens a tag, or
   its first line is a role header. Any other paragraph is copied back as it was.
4. Blank lines are copied through, so paragraph breaks in the source remain.

`parseDoc(lines)` splits a block into its description and its tags. Lines before the first tag
form the description. A role header on the first line contributes its text to the description and
does not open a tag. Each tag then collects the lines that follow it until the next tag. Leading
and trailing blank lines are trimmed from every body.

`renderDoc(lines)` builds the description, then one block per section in the fixed order, then one
block per unknown tag, and joins the non-empty blocks with blank lines.

`formatSignatureHelp` gives each parameter documentation from the `@param` tags of its signature:

- Each parameter's name is read from its label. A label given as a range is cut from the signature
  label, and the name is the text before the first colon.
- If any parameter label names a parameter, each parameter takes the `@param` whose subject equals
  its name. A parameter without a match gets no documentation.
- If no label names a parameter, the `@param` tags are matched by position, but only when their
  count equals the parameter count.
- A parameter that already carries documentation keeps it. The signature's own documentation is
  then formatted with `formatDocText`.

`formatMarkdown` keeps the markdown flags of a `MarkdownString` (theme icons, trust, HTML
support, base URI) when it builds the rewritten value. Values of other shapes are returned as they
arrived.

## Negative Logic (Prohibited Paths)

- Never rewrite text inside a code fence. A `@param` line in an example is code, not a tag.
- Never touch a paragraph with no tag and no role header. Prose that merely contains an `@`, such
  as an address, is returned exactly as sent.
- Never drop an unknown tag. It renders as `**@name**` followed by its text.
- Never assign a parameter's `@param` text by position when some label names a parameter. A
  positional guess under named labels could attach text to the wrong parameter.
- Never require a compiler release. The layout is client-side code; the server sends the same text
  it always did.
- Never change what the server sends. The module only rewrites the value the middleware receives.

## Grill Log

- **Q:** Why do the rewrite in the extension rather than in the language server? **A:** The
  extension ships on its own schedule, so a layout change needs no compiler release. The server
  already sends each doc line on its own line, so the client has everything it needs.
- **Q:** Why a fixed section order rather than the order the author wrote the tags? **A:** A reader
  scanning several declarations finds parameters, then return, then examples in the same place each
  time. The author's tag order varies from file to file.
- **Q:** Why match parameters by position only when no label names one and the counts agree?
  **A:** A name match is authoritative, so it always wins. Position is a guess, and it is only
  safe when every parameter is accounted for on both sides. When the counts differ, no parameter
  receives text rather than the wrong one.

## Referenced by

[[VS Code Extension]] · [[VS Code Doc Layout Tests]] · [[src/_MOC]]
