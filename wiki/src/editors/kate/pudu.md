---
type: module
path: "@root/editors/kate/pudu.xml"
fidelity: Active
tags: [editor, kate, syntax, highlighting]
aliases: [Kate Syntax]
---
# Kate Syntax

The KSyntaxHighlighting definition for Pudu, used by Kate and other editors built on that library.
It names the language `Pudu`, claims `*.pudu`, and defines the keyword and literal lists, the
contexts for code, strings, character literals, interpolation, comments, and documentation
comments, and the item styles that map each token class to a default style.

## Purpose

Colour Pudu in Kate, and name the highlighting mode that the LSP Client uses to decide when to
start the server.

## Interface

- `<language name="Pudu" section="Sources" extensions="*.pudu" version="1" kateversion="5.0" indenter="cstyle">`.
- Lists: `keywords` (the same reserved words as the Vim and Emacs files) and `literals` (`true`,
  `false`, `null`).
- Contexts:

| Context | Role |
| --- | --- |
| `Normal` | Code: `///` starts a doc comment, `//` and `/*` start comments, keywords, literals, attributes, types, numbers, and braces that open and close a fold region. |
| `String` | Escapes, and `{` that opens an interpolation; `"` ends the string. |
| `Interpolation` | Includes `Normal` until its matching `}`. |
| `Char` | Escapes, ends at `'`. |
| `Comment`, `BlockComment` | Line and block comments; `BlockComment` ends at `*/` and closes the region. |
| `DocComment` | Highlights `@tag` words. |

- `itemDatas` map each attribute to a default style: `Keyword` to `dsKeyword`, `Type` to
  `dsDataType`, `Attribute` to `dsAttribute`, `Number` to `dsDecVal`, and so on.
- `general` declares `//` and `/* */` comments and case-sensitive keywords.

## Behaviour

- Kate applies the first matching rule at each position, so `///` is tested before `//`.
- The block comment and brace rules begin regions, so Kate folds blocks.

## Prohibited Paths

- Never rename the language from `Pudu`. The `highlightingModeRegex` in
  [[Kate LSP Settings]] matches that exact name, and a different name would leave the server
  unstarted.
- Never drop the `Interpolation` context. Without it, the closing brace of an interpolation would
  end the string early or be coloured as text.

## Grill Log

- **Q:** Why does Kate need a syntax file for the server to start? **A:** The LSP Client starts a
  server by highlighting mode, not by file extension. The syntax file defines the mode `Pudu`, so
  the server starts only for buffers in that mode.
- **Q:** Why are the keyword lists written out instead of generated? **A:** The file is a standalone
  KDE definition with no build step, so it carries its own lists; the Vim, Emacs, and Sublime
  files hold the same words and are reviewed with it when the language adds a keyword.

## Referenced by

[[Kate LSP Settings]] · [[Helix Languages]] · [[src/_MOC]]
