---
type: module
path: "@root/editors/vscode/src/docs/tags.js"
fidelity: Active
tags: [editor, vscode, docs, constants]
aliases: [VS Code Doc Tags]
---
# VS Code Doc Tags

The constant table of every doc comment tag the layout knows. It holds no logic and imports
nothing. [[VS Code Doc Parse]], [[VS Code Doc Inline]], and [[VS Code Doc Render]] read it; none of
them keeps a list of tags of its own.

## Purpose

State, in one place, what each JSDoc block tag means for the layout: how its value reads, which
section it renders in, and the label it carries when it renders as a line.

## Interface

Exports: `TAGS`, `SYNONYMS`, `SECTION_ORDER`, `canonicalTag`.

### `TAGS`

Keyed by canonical tag name. Each entry has a `shape`, a `section`, and optionally a `label` or a
`word`.

| Shape | Reads as | Used by |
| --- | --- | --- |
| `named` | `{type} name - text`, with `[name]` and `[name=default]` for optional ones | `param`, `typeParam`, `property`, `field` |
| `typed` | `{type} text` | `returns`, `yields`, `throws`, `type` |
| `path` | `{type} name`, a name the declaration relates to | the relation tags such as `augments`, `memberof`, `fires` |
| `text` | free text | `see`, `todo`, `deprecated`, `description`, the meta tags |
| `code` | lines kept as written, with an optional `<caption>` on the tag line | `example` |
| `flag` | no value, or a single word | `access`, `abstract`, `private`, `readonly`, and the rest |

A `flag` entry may carry `word`, the text shown in place of the tag name (`inheritdoc` reads
`inherits documentation`, `readonly` reads `read-only`).

### `SYNONYMS`

Other spellings of a canonical tag, all compared in lower case. Examples: `arg` and `argument` to
`param`; `return` to `returns`; `yield` to `yields`; `exception` to `throws`; `prop` to `property`;
`template` to `typeParam`; `extends` to `augments`; `desc` to `description`; `const` to `constant`;
`constructor` to `class`; `func` and `method` to `function`; `var` to `member`; `emits` to `fires`;
`host` to `external`; `defaultvalue` to `default`; `virtual` to `abstract`; `fileoverview` and
`overview` to `file`.

### `SECTION_ORDER`

The sections in the order a reader meets them, each with its heading and its layout. The layouts
are `prose`, `flags`, `named`, `typed`, `typedList`, `labelled`, `code`, and `list`. The layout
names are the keys [[VS Code Doc Render]] switches on.

### `canonicalTag(written)`

Returns the canonical name for a written tag, comparing in lower case, first against the names in
`TAGS` and then against `SYNONYMS`. Returns `null` for a name in neither. A `null` result is not an
error: the parser keeps the tag and the renderer shows it as written.

## Algorithm

The table is built once at load. `CANONICAL` maps every lower-cased name in `TAGS` to its
canonical spelling, so `canonicalTag` is one lookup in each of two objects.

## Prohibited Paths

- Never add a tag in a second place. A tag belongs in `TAGS`, with a synonym in `SYNONYMS` if it
  has other spellings. A duplicate entry elsewhere would let the parser and the renderer disagree.
- Never import another module of the folder into this file. The table must stay a leaf, so every
  other module can read it without a cycle.
- Never hard-code a section outside the table. The section a tag renders in lives in `TAGS`, so
  moving a tag to another section is one edit.

## Grill Log

- **Q:** Why one table for the tags and their synonyms? **A:** One place to add a tag, and every
  surface agrees. The parser decides where a tag's text goes, the renderer decides how it reads, and
  both look it up in the same table. A synonym is a lookup entry rather than a copy of the tag, so
  `@arg` and `@param` can never render differently.
- **Q:** Why keep `SECTION_ORDER` beside the tag table rather than in the renderer? **A:** The
  section a tag belongs to and the order the sections read in are both facts about the tags. Keeping
  them together means a new section needs its tags and its place in the reading order in one file.
- **Q:** Why compare names in lower case? **A:** JSDoc tag names are written in several cases in
  the wild (`@Param`, `@RETURNS`). Lower-casing the lookup accepts them all without a table entry
  for each spelling.

## Referenced by

[[VS Code Doc Layout]] · [[VS Code Doc Parse]] · [[VS Code Doc Inline]] · [[VS Code Doc Render]] ·
[[src/_MOC]]
