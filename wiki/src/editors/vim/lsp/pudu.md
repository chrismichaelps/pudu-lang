---
type: module
path: "@root/editors/vim/lsp/pudu.lua"
fidelity: Active
tags: [editor, neovim, lsp]
aliases: [Neovim LSP Config]
---
# Neovim LSP Config

The Neovim language server configuration for Pudu. The file returns a table that Neovim reads
from the `lsp/` directory of the runtime path when a script calls `vim.lsp.enable("pudu")`. It
names the command, the filetype, and the markers that locate the project root.

## Purpose

Start `pudu lsp` for Pudu buffers under Neovim 0.11 or later, rooted at the nearest project
manifest.

## Interface

The returned table:

| Key | Value |
| --- | --- |
| `cmd` | `{ "pudu", "lsp" }` |
| `filetypes` | `{ "pudu" }` |
| `root_markers` | `{ "pudu.toml", ".git" }` |

## Behaviour

- Neovim searches upward from each buffer for `pudu.toml`, then `.git`. A project with a manifest
  roots at the manifest's directory; a loose file roots at the repository.
- The command runs the `pudu` on the search path, so the executable must be installed.

## Prohibited Paths

- Never read this file from Vim. It is a Lua return value, and Vim never evaluates the `lsp/`
  directory; the Vim path is [[Vim Plugin]].
- Never list a second command here. Each buffer gets one server, and a second entry would split
  requests between two processes.

## Grill Log

- **Q:** Why `root_markers` rather than a fixed root? **A:** A `pudu.toml` marks a package, and a
  file outside any package still needs a root. Falling back to `.git` gives every file one.
- **Q:** Why does this file sit beside the Vimscript files if only Neovim reads it? **A:** Neovim
  finds `lsp/` on the same runtime path as `ftdetect/`, `syntax/`, and the others, so one folder
  serves both editors and the Vimscript files handle the Vim side.

## Referenced by

[[Vim Plugin]] · [[Vim Syntax]] · [[src/_MOC]]
