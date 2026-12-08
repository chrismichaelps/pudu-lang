---
type: module
path: "@root/editors/vscode/src/docs/parse.js"
fidelity: Active
tags: [editor, vscode, docs, parser]
aliases: [VS Code Doc Parse]
---
# VS Code Doc Parse

Reads the lines of one doc block into a description and a list of tags. It depends only on
[[VS Code Doc Tags]], for the table that says how a tag's value is shaped. [[VS Code Doc Render]]
and [[VS Code Doc Layout]] read its output.

## Purpose

Split a doc block into what it says before its first tag and what each tag says, and read each
tag's value into its parts (type, name, optional marker, default, caption, body) in the shape the
table gives it.

## Interface

Exports: `parseDoc(lines)`, `opensTag(line, first)`.

### `parseDoc(lines)`

Returns `{ description, tags }`. Lines before the first tag form `description`. Each tag collects the
lines that follow it until the next tag opens, and its `body` has its leading and trailing blank lines
removed. Each tag records `written` (the name as typed), `name` (the canonical name, or the written
name when unknown), `spec` (its table entry, or `undefined` for an unknown tag), `type`, `subject`,
`optional`, `fallback`, `caption`, and `body`.

A role header on the first line (`@Upper.Dotted — text`) adds its text to the description and opens no
tag.

### `opensTag(line, first)`

Returns true when a line opens a tag or, on the first line only, is a role header. The rules for a
tag opening are in the next section.

## Algorithm

**Which lines open a tag.** A line opens a tag when it starts, after optional spaces, with `@` and a
letter word followed by a space or the end of the line. The word opens the tag when it is a known
name or synonym in any case, or when it begins with a lower-case letter. An unknown word that starts
with an upper-case letter does not open a tag and stays in the text.

**How a value is read.** The value depends on the tag's shape:

- `named`: a leading `{type}` is read by matching braces, so nested generics such as
  `Promise<{a: number}>` stay whole. A trailing `=` inside the braces marks the type optional, and
  the `=` is removed from the type. Then the name: a bracketed `[name]` or `[name=default]` is
  optional, with the default after the `=`. Otherwise the name is the text up to the first space,
  and a dotted name such as `employee.name` stays whole. A leading `[]` is not treated as a bracket,
  so a name such as `[].item` is read whole. Then a leading hyphen and space before the description
  is removed.
- `typed`: the `{type}` and then the text, with a leading hyphen and space removed.
- `path`: the `{type}`, then the rest as the subject.
- `code`: an optional `<caption>...</caption>` at the start, then the rest as the first line of the
  body. Later lines are kept as written.
- `text` and `flag`: the whole value as one body line.

A `...` before a type (`{...number}`) is not removed. It stays in the type text and renders as
written.

## Prohibited Paths

- Never treat a line that opens with a capitalised word as a tag. A line such as `@Smf.Store.Entities —`
  is a header, not an unknown tag, and an upper-case word that is not a known name is prose.
- Never read a `{type}` with a pattern. Braces nest in types, so the value is read by counting depth.
- Never drop an unknown tag. It is returned with `spec` undefined so that the renderer can show it.
- Never read a role header anywhere but the first line. A later line that looks like one is text.

## Grill Log

- **Q:** Why does an unknown lower-case tag open a tag while an unknown capitalised word does not?
  **A:** Lower-case words after `@` are the tag syntax the tools write, including ones this table
  does not know yet, so they are kept as tags and shown. A capitalised `@Name.Path` is the role
  header form, which the first line reads, and anywhere else it is prose.
- **Q:** Why read a `{type}` by counting braces rather than with a pattern? **A:** Types nest:
  `Promise<{ok: boolean}>` has braces inside its braces. A pattern that stops at the first `}` would
  cut the type in half and put the rest into the name.
- **Q:** Why is a continuation line joined to its tag rather than starting a new one? **A:** The
  server sends every doc line on its own line, so a tag's description often runs over several.
  Each line after a tag, until the next tag opens, belongs to that tag.

## Referenced by

[[VS Code Doc Layout]] · [[VS Code Doc Render]] · [[VS Code Doc Tags]] · [[src/_MOC]]
