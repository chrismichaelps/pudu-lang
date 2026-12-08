---
type: module
path: "@root/editors/kate/lspclient.json"
fidelity: Active
tags: [editor, kate, lsp, settings]
aliases: [Kate LSP Settings]
---
# Kate LSP Settings

The server entry for Kate's LSP Client plugin. It is a JSON fragment with one `servers` object
holding a `pudu` entry, meant to be merged into the plugin's user server settings. The entry runs
`pudu lsp`, roots a project at `pudu.toml`, and runs only in buffers whose highlighting mode name
matches `^Pudu$`.

## Purpose

Start the Pudu language server in Kate for Pudu buffers, rooted at the nearest manifest.

## Interface

`servers.pudu`:

| Key | Value |
| --- | --- |
| `command` | `["pudu", "lsp"]` |
| `rootIndicationFileNames` | `["pudu.toml"]` |
| `highlightingModeRegex` | `^Pudu$` |

## Behaviour

- Kate matches the highlighting mode of the open document against `highlightingModeRegex`. Only
  documents in the `Pudu` mode, which the syntax file in [[Kate Syntax]] defines, start the server.
- The root is the nearest directory holding `pudu.toml`.

## Prohibited Paths

- Never replace the regex with a file extension pattern. The mode is the trigger; an extension
  match would start the server for documents Kate has not highlighted as Pudu.
- Never merge this entry over another `pudu` server entry without reviewing it. The entry carries
  the command and root rule together, and a partial merge would split them.

## Grill Log

- **Q:** Why gate the server on highlighting mode rather than on every `.pudu` file? **A:** The
  mode is set by the syntax file, so a file that the syntax file does not claim never starts the
  server. The gate keeps the server to buffers Kate can colour.
- **Q:** Why root at `pudu.toml` only and not `.git`? **A:** The Kate setting reads one indication
  list, and `pudu.toml` marks a Pudu package. The Vim and Neovim files also fall back to `.git`,
  which Kate's list does not need for a file outside a package.

## Referenced by

[[Kate Syntax]] · [[src/_MOC]]
