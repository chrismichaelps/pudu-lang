---
type: module
path: "@root/editors/vim/syntax/pudu.vim"
fidelity: Active
tags: [editor, vim, neovim, syntax, highlighting]
aliases: [Vim Syntax]
---
# Vim Syntax

The syntax definition for `pudu` buffers, shared by Vim and Neovim. It groups the language's words
into keyword, boolean, type, constant, function, attribute, number, string, character, and comment
classes, links each to a standard highlight group, and records `b:current_syntax` so it loads once.
Once a language server attaches, its semantic tokens refine these colours.

## Purpose

Colour Pudu code before any server runs, and keep the colour of each word predictable from its
spelling alone.

## Interface

Syntax items and the groups they link to:

| Item | Pattern | Group |
| --- | --- | --- |
| `puduKeyword` | the reserved words, including `derive`, `derives`, `attribute`, `scope` | `Keyword` |
| `puduBoolean` | `true`, `false`, `null` | `Boolean` |
| `puduType` | a capitalised word | `Type` |
| `puduConstant` | capitals, digits, and underscores | `Constant` |
| `puduFunction` | the name after `fn` | `Function` |
| `puduAttribute` | `@name` | `PreProc` |
| `puduNumber` | decimal and `0b`, `0o`, `0x` forms with suffixes | `Number` |
| `puduString`, `puduChar`, `puduEscape` | quoted text and escapes | `String`, `Character`, `SpecialChar` |
| `puduInterpolation` | `{ }` inside a string | `Delimiter` for the braces |
| `puduComment`, `puduDocComment`, `puduDocTag` | `//`, `///`, `/* */`, and `@tag` in doc comments | `Comment`, `SpecialComment` |

`puduTodo` marks `TODO`, `FIXME`, `XXX`, and `NOTE` inside comments.

## Algorithm

- The function name match is `\%(\<fn\s\+\)\@<=[a-z_][A-Za-z0-9_]*`. The lookbehind makes the
  match start at the name, not at `fn`.
- `puduBlock` is a transparent region between `{` and `}` with folding, so a block folds and its
  contents keep the enclosing highlighting.
- A string's interpolation is a region that contains the top-level syntax again, so code inside
  `{ }` in a string is coloured as code and the closing brace ends it.

## Behaviour

- `hi def link` makes every group default to a standard group, so a colour scheme overrides Pudu
  without touching this file.
- `b:current_syntax` is set at the end, so a second load exits at the first line.

## Prohibited Paths

- Never add a keyword that is only contextual to the keyword list without a position rule; the
  contextual words are coloured everywhere they appear here, and the server corrects the rest.
- Never replace `hi def link` with explicit colours. A scheme then cannot restyle Pudu.

## Grill Log

- **Q:** Why does the function name use a lookbehind rather than matching `fn name` together?
  **A:** Vim's keywords win over a match that begins at the same column. A match starting at `fn`
  would lose to the keyword rule, so the match begins after `fn` with a lookbehind.
- **Q:** One folder serves Vim and Neovim, so why is this file written for both? **A:** Vimscript
  runs in both editors, and the syntax groups it uses exist in both. The Neovim-only server setup
  lives in a separate file, so this file needs no version check.

## Referenced by

[[Vim Filetype Detection]] · [[Vim Filetype Plugin]] · [[Vim Plugin]] · [[Neovim LSP Config]] · [[src/_MOC]]
