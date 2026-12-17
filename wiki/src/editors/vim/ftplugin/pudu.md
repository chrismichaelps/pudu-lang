---
type: module
path: "@root/editors/vim/ftplugin/pudu.vim"
fidelity: Active
tags: [editor, vim, neovim, buffer-options]
aliases: [Vim Filetype Plugin]
---
# Vim Filetype Plugin

The buffer options for `pudu` buffers in Vim and Neovim. It sets indentation width, the comment
forms the editor uses for `gc`-style toggling and comment continuation, and format options, then
records how to undo them. It runs once per buffer, guarded by `b:did_ftplugin`.

## Purpose

Give Pudu buffers the language's own spacing and comment conventions without changing any global
option.

## Interface

Buffer-local settings:

| Option | Value | Meaning |
| --- | --- | --- |
| `expandtab`, `shiftwidth`, `softtabstop` | on, 2, 2 | Two spaces per level, tabs expanded. |
| `commentstring` | `// %s` | Line comments. |
| `comments` | `s1:/*,mb:*,ex:*/,:///,://` | Block comments, `///` and `//` continuation. |
| `formatoptions` | `+=croql` | Continue comments with `c` and `r` and `o`, long-line handling with `q` and `l`. |

`b:undo_ftplugin` restores every option set here with the `<` form, so `:setfiletype` back to a
different type leaves no Pudu settings behind.

## Behaviour

- If `b:did_ftplugin` is already set, the file exits before any change, so reloading the filetype
  does not stack settings.
- Only `setlocal` is used, so a window or buffer opened later keeps its global defaults.

## Prohibited Paths

- Never use `setglobal` or `set` here. A Pudu setting must not leak into other filetypes.
- Never change `indentexpr` here; that belongs to [[Vim Indent]], which owns indentation.

## Grill Log

- **Q:** Why two spaces when the Emacs and Helix files use the same value? **A:** It is the
  language's own indentation width, so every editor that reads the setup agrees on it.
- **Q:** Why `formatoptions+=croql` rather than a smaller set? **A:** It keeps comment leaders
  when a line breaks inside a `//` or `///` comment, and it preserves the `ex:*/` closing form that
  the `comments` option defines.

## Referenced by

[[Vim Filetype Detection]] · [[Vim Indent]] · [[src/_MOC]]
