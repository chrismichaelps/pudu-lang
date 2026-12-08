---
type: module
path: "@root/editors/vscode/src/docs/render.js"
fidelity: Active
tags: [editor, vscode, docs, markdown]
aliases: [VS Code Doc Render]
---
# VS Code Doc Render

Turns a parsed doc block into markdown sections, and matches each parameter to its `@param` text.
It reads [[VS Code Doc Parse]] for the tags, [[VS Code Doc Inline]] for inline tags and author
addresses, and [[VS Code Doc Tags]] for the section order. [[VS Code Doc Layout]] calls it.

## Purpose

Lay out one doc block in a fixed reading order, so a reader finds the parameters, the return, and the
examples in the same place on every declaration.

## Interface

Exports: `renderDoc(lines)`, `parameterTexts(lines, names)`.

### `renderDoc(lines)`

Returns the markdown of one doc block. The description comes first. It holds the description lines
from the parser and the text of the `description`-section tags (`summary`, `description`,
`classdesc`, `file`), with a blank line between the two when both exist. Then each section in
`SECTION_ORDER` order, with a section omitted when it has no tags. Then one line per tag outside the
table. The blocks are joined with blank lines.

The sections in reading order are: Deprecated, flags, Type parameters, Parameters, Properties,
Fields, Returns, Yields, Throws, labelled details, Example, See, To do, and labelled meta.

Layouts by section:

| Layout | Sections | Shape |
| --- | --- | --- |
| `named` | Type parameters, Parameters, Properties, Fields | a list; each item `` `name` · `type` · *optional, default `v`* — text ``; a dotted name indents under its documented parent by two spaces per level |
| `typed` | Returns, Yields | one line: `**Returns** `type` — text` |
| `typedList` | Throws | a list of typed lines |
| `prose` | Deprecated | one line: `**Deprecated** text` |
| `flags` | flags | one italic line of flag words joined by ` · `; `access` shows its value, `readonly` reads `read-only` |
| `labelled` | details and meta | one bold label per line; `author` becomes a mail link, `default` is code, the relation tags show their type and name |
| `code` | Example | a fenced `pudu` block for each example, with the caption in italic above it |
| `list` | See, To do | a list; a bare name such as `Team` or `Project#assign` is code, other text is rendered inline |

A tag outside the table renders as `**@name** text`, with the name as written.

### `parameterTexts(lines, names)`

Returns one string or `null` for each entry of `names`, which are the parameter names taken from a
signature label. The top-level `@param` tags are the candidates: those whose subject has no `.` and no
`[`. When any name is known, each name takes the candidate with the same subject. When no name is
known, the candidates are matched by place, but only when their count equals the number of names.

## Algorithm

`renderDoc`:

1. Parse the lines and collect the description-section tags into the prose.
2. Build each section's block from the tags whose table entry names that section. Named sections
   first collect the set of documented subjects, with `[]` removed, so each dotted name can count
   how many documented parents it sits under.
3. Append one line for each tag with no table entry.
4. Join the non-empty blocks.

For a named item, the depth is the count of documented prefixes of its dotted name. `a.b` under a
documented `a` has depth one, and `a[].b` is read as `a.b`.

## Prohibited Paths

- Never assign a parameter's text by position when a label names the parameter. The name is the
  authority, and a positional guess is used only when no name is known.
- Never match by position when the counts differ. No parameter then receives text, which is safer than
  the wrong text.
- Never drop a tag because it has no table entry. An unknown tag is kept and shown under its name.
- Never count a nested parameter when matching by position. A nested name is a field of a parameter,
  not a parameter of the signature.

## Grill Log

- **Q:** Why does positional matching ignore nested dotted parameters? **A:** A nested name such as
  `employee.name` describes a field of the `employee` parameter, not a parameter of its own. Counting
  it would make the number of `@param` tags disagree with the number of parameters, and the text of
  `employee.name` would land on the wrong parameter. The nested item still renders, indented under its
  parent in the Parameters list, so no text is lost.
- **Q:** Why keep an unknown tag rather than hide it? **A:** A tag the table does not know is usually
  a tag the author meant, from a tool or a convention the layout has not caught up with. Showing it as
  `**@name** text` keeps the text visible and makes the gap obvious, where dropping it would hide
  the author's words without any sign.
- **Q:** Why a fixed section order rather than the order the author wrote the tags? **A:** A reader
  scanning several declarations finds the parameters, the return, and the examples in the same place
  each time. The author's tag order varies from file to file.

## Referenced by

[[VS Code Doc Layout]] · [[VS Code Doc Parse]] · [[VS Code Doc Inline]] · [[VS Code Doc Tags]] ·
[[VS Code Doc Layout Tests]] · [[src/_MOC]]
