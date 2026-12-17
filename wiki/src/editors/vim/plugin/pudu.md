---
type: module
path: "@root/editors/vim/plugin/pudu.vim"
fidelity: Active
tags: [editor, vim, lsp, plugin]
aliases: [Vim Plugin]
---
# Vim Plugin

The plugin script that registers `pudu lsp` with Vim's language server plugins. It recognises
yegappan/lsp and vim-lsp, and it stays silent when neither is installed. It exits at once under
Neovim, where [[Neovim LSP Config]] starts the server instead.

## Purpose

Let a Vim user who has a language client plugin get the Pudu server with no further setup beyond
putting the folder on the runtime path.

## Interface

- Guard: `g:loaded_pudu` makes the script run once; `has("nvim")` makes it return early.
- `g:pudu_command` (default `pudu`) is the executable. It is read with `get`, so a value set in
  `vimrc` before the plugin loads is kept.
- `s:RegisterYegappan()` runs on the `LspSetup` user event and calls `LspAddServer` with the name
  `pudu`, the filetype `pudu`, the path from `exepath(g:pudu_command)`, the arguments `lsp`, and
  the root search list `pudu.toml` then `.git`.
- `s:RegisterVimLsp()` runs on the `lsp_setup` user event and calls `lsp#register_server` with the
  name `pudu`, a command of `[g:pudu_command, "lsp"]`, a root found from the nearest `pudu.toml` or
  `.git/`, and an allowlist of `pudu`.

## Behaviour

- Each registration waits for its plugin's own setup event, so the script does not depend on
  whether the client plugin loaded before or after it.
- Both handlers live in the `pudu_lsp` group, which is cleared at each load.

## Prohibited Paths

- Never start the server from this script directly. Registration hands the start to the client
  plugin, which owns the process and its restarts.
- Never register under Neovim. The Neovim path would start the server twice.

## Grill Log

- **Q:** Why register on `LspSetup` and `lsp_setup` rather than at load time? **A:** Those
  events are fired by the client plugins when they are ready to accept servers. Registering at
  load time would depend on the order of plugin loading, which varies by user.
- **Q:** Why does the script return early under Neovim? **A:** Neovim 0.11 starts language servers
  from `lsp/pudu.lua` with `vim.lsp.enable`. Registering here as well would start a second server
  for every Pudu buffer.

## Referenced by

[[Vim Syntax]] · [[Neovim LSP Config]] · [[src/_MOC]]
