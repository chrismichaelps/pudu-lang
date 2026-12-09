---
type: module
path: "@root/editors/emacs/pudu-mode.el"
fidelity: Active
tags: [editor, emacs, lsp, major-mode]
aliases: [Emacs Pudu Mode]
---
# Emacs Pudu Mode

The Emacs major mode for Pudu. It provides a syntax table, font-lock rules, a comment setup, a
bracket-depth indentation command, and an imenu index. It also registers `pudu lsp` with eglot
and lsp-mode, each only after that package has loaded. The file is installed by adding its folder
to `load-path`.

## Purpose

Give `.pudu` files the same colouring, comments, indentation, and navigation as the other
editors, and start the same language server through either Emacs client.

## Interface

- `pudu-mode`, a `prog-mode` derivative, autoloaded and claimed for `\.pudu\'` in
  `auto-mode-alist`.
- Customisation group `pudu` with `pudu-indent-offset` (default 2) and `pudu-command` (default
  `pudu`).
- `pudu-keywords`, `pudu-font-lock-keywords`, `pudu-mode-syntax-table`, and
  `pudu-imenu-generic-expression`.
- `pudu-indent-line`, the indentation command, and `pudu--syntactic-face`, which colours strings,
  comments, and `///` documentation.
- `pudu--server-command`, returning `(pudu-command "lsp")`.

## Behaviour

- The syntax table makes `/` a two-character comment starter and `*` its pair, `//` ends at a
  newline, `@` and `_` are symbol constituents, and both quote characters are string delimiters.
- Indentation reads the parse depth at the start of the line with `syntax-ppss`. A line whose first
  non-blank character is `]`, `)`, or `}` is indented one level less than its depth. The result
  is `pudu-indent-offset` times that level.
- The command only moves the indentation when point is inside the leading whitespace; otherwise
  it re-indents and keeps point on the same text.
- The mode sets `electric-indent-chars` to add `}`, `)`, and `]`, so typing one re-indents the line.
- The eglot entry is added when eglot loads, and the lsp-mode client when lsp-mode loads, both
  with `with-eval-after-load`.

## Prohibited Paths

- Never start the server outside a Pudu buffer. The eglot entry is keyed on `pudu-mode`, and the
  lsp-mode client activates on the `pudu` language identifier only.
- Never force `indent-tabs-mode` on from a file-local setting. The mode sets it to `nil` for
  Pudu buffers, and a file that asks for tabs would conflict with the Pudu indentation rule.

## Grill Log

- **Q:** Why register the servers inside `with-eval-after-load` rather than at the top of the
  file? **A:** Each client is optional. Referencing `eglot-server-programs` or `lsp-mode` before
  either loads would fail, and the deferred form lets the mode load with neither installed.
- **Q:** Why compute indentation from `syntax-ppss` rather than the previous line? **A:** The parse
  state gives the true bracket depth at the line start, including brackets opened several lines
  up, so a line after a closed block returns to the right level.

## Referenced by

[[Vim Syntax]] · [[Helix Languages]] · [[src/_MOC]]
