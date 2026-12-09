---
type: module
path: "@root/editors/sublime/LSP-pudu.sublime-settings"
fidelity: Active
tags: [editor, sublime, lsp, settings]
aliases: [Sublime LSP Settings]
---
# Sublime LSP Settings

The settings fragment that registers `pudu lsp` with the LSP package for Sublime Text. Its comment
asks the user to merge the `clients` entry into the LSP package's settings; it is not a standalone
configuration. The entry is keyed `pudu` and enables the client for `source.pudu`.

## Purpose

Start the Pudu language server in Sublime Text through the LSP package, with the same command used
by the other editors.

## Interface

`clients.pudu`:

| Key | Value |
| --- | --- |
| `enabled` | `true` |
| `command` | `["pudu", "lsp"]` |
| `selector` | `source.pudu` |

## Behaviour

- The LSP package starts the command for a buffer whose scope matches `selector`.
- The command is resolved on the `PATH` of the environment Sublime was started with.

## Prohibited Paths

- Never install this file as a package. It is a fragment; installing it alone would create a
  settings file that the LSP package does not read.
- Never change the command to a different server. Diagnostics must come from `pudu lsp`.

## Grill Log

- **Q:** Why a merge fragment rather than a complete settings file? **A:** The LSP package owns its
  own settings file, which also holds the user's other client entries. The fragment adds one
  `pudu` entry to that file and leaves the rest untouched.
- **Q:** Why select on `source.pudu` rather than a file extension? **A:** The scope is the grammar's
  scope name, so the server attaches to the same buffers that the grammar colours.

## Referenced by

[[Sublime Grammar]] · [[src/_MOC]]
