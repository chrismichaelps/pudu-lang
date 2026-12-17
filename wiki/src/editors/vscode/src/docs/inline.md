---
type: module
path: "@root/editors/vscode/src/docs/inline.js"
fidelity: Active
tags: [editor, vscode, docs, markdown]
aliases: [VS Code Doc Inline]
---
# VS Code Doc Inline

Turns inline doc tags and author addresses into markdown. It imports nothing: it reads text and
returns text. [[VS Code Doc Render]] calls it on every line that can carry a tag.

## Purpose

Show `{@link}` and the related inline tags as readable text or markdown links, and show an author's
mail address as a mail link, in the same layout as the rest of a doc block.

## Interface

Exports: `renderInline(text)`, `renderAuthor(text)`.

### `renderInline(text)`

Replaces, in order:

- `{@link target}`, `{@link target|text}`, `{@link target text}`, `{@linkcode}`, `{@linkplain}`,
  `{@tutorial}`, and `{@code}`, each with an optional `[text]` in front of the tag. The text in
  front wins over the text after the target, so `[text]{@link target}` shows `text`.
- `{@inheritDoc}`, matched in any case, becomes the italic phrase *inherits documentation*.

The rendering of one link depends on its kind and its target:

| Kind and target | Renders as |
| --- | --- |
| `code` | the target and label in code |
| a URL (`http`, `https`, or `mailto`) | a markdown link; under `linkcode` the shown text is in code |
| `linkplain` | the label, or the target when there is no label |
| any other `link` with a label | `label (`target`)` |
| any other `link` without a label, or `linkcode` with or without one | the label, or the target when there is no label, in code |

### `renderAuthor(text)`

Reads `Name <address>`, where the address contains an `@` and no spaces or angle brackets, and returns
`[Name](mailto:address)`. When the name is empty the address is shown as the name. Text that does
not match the pattern goes through `renderInline`.

## Algorithm

`renderInline` applies the link pattern once, with a replacer that picks the rendering from the
table above, and then applies the inherit pattern. The link pattern takes the target as the first
run of characters with no `}`, `|`, or whitespace, and the text as whatever follows the separator.

## Prohibited Paths

- Never render a link to a target that is not a URL as a clickable link. A name such as `Project` is
  a symbol in the workspace, and a markdown link to it would point nowhere.
- Never drop the target of a link that has no label. The target is the only text the reader gets.
- Never add a fetch or a lookup here. The module is pure text rewriting, so it cannot fail on a
  missing file or a slow network.

## Grill Log

- **Q:** Why does a symbol link show `label (`target`)` rather than a link? **A:** A workspace
  symbol has no URL in the hover. The target written in code keeps the name readable and lets the
  reader copy it, and the label, which the author chose, leads.
- **Q:** Why is the link target matched only up to a bar or whitespace? **A:** The three syntaxes
  of `{@link}` (`target|text`, `target text`, and bare `target`) all end the target at the first
  separator. Reading the target up to the first separator keeps one pattern for all three.
- **Q:** Why are mail addresses handled here and not in the renderer? **A:** An author line is one
  line of text with a link inside it. Keeping the address pattern beside the link pattern means
  both produce markdown links from the same kind of input.

## Referenced by

[[VS Code Doc Layout]] · [[VS Code Doc Render]] · [[VS Code Doc Parse]] · [[src/_MOC]]
