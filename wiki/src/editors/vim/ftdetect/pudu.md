---
type: module
path: "@root/editors/vim/ftdetect/pudu.vim"
fidelity: Active
tags: [editor, vim, neovim, filetype]
aliases: [Vim Filetype Detection]
---
# Vim Filetype Detection

The filetype detection script for Vim and Neovim. It is one autocommand that sets the `pudu`
filetype on every buffer whose name ends in `.pudu`, whether the buffer is read from disk or
created new. Vim loads it from `ftdetect/` in the runtime path, which is why
[[Vim Ftplugin]], [[Vim Indent]], and [[Vim Syntax]] activate once this runs.

## Purpose

Name the language of each `.pudu` buffer so the filetype plugins, the syntax file, and the
language server registrations all select on one value.

## Interface

Content: a single autocommand in the ambient group, `autocmd BufRead,BufNewFile *.pudu setfiletype pudu`.

## Behaviour

- `BufRead` covers files opened from disk; `BufNewFile` covers a new file whose name already ends
  in `.pudu`.
- `setfiletype` sets `filetype` and runs the matching filetype events, so no other setting is
  touched here.

## Prohibited Paths

- Never set `filetype` from file contents. The extension is the only signal, so a file is never
  reclassified by its first line.
- Never add a second detection rule for the same extension. A competing rule would decide which
  filetype a buffer gets, and the first match would win silently.

## Grill Log

- **Q:** Why both `BufRead` and `BufNewFile`? **A:** Opening an existing file and creating one with
  the extension in its name both need the filetype. Listing only `BufRead` would leave a new buffer
  with no filetype until it is saved and reopened.
- **Q:** Why use `setfiletype` rather than `set filetype=pudu`? **A:** `setfiletype` sets the
  filetype only when the buffer has none yet, so a buffer whose filetype a user already chose
  keeps it, and it fires the `FileType` event that the ftplugin and indent files depend on.

## Referenced by

[[Vim Ftplugin]] · [[Vim Indent]] · [[Vim Syntax]] · [[src/_MOC]]
