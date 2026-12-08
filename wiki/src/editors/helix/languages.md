---
type: module
path: "@root/editors/helix/languages.toml"
fidelity: Active
tags: [editor, helix, lsp, configuration]
aliases: [Helix Languages]
---
# Helix Languages

The Helix configuration fragment for Pudu. It holds one `[[language]]` table and one
`[language-server.pudu]` table, meant to be copied into the user's Helix `languages.toml`. The
language table maps `.pudu` files and the `pudu.toml` root marker to the `pudu` server, and sets
comment tokens and two-space indentation. The server table starts `pudu lsp`.

## Purpose

Give Helix every language server feature for Pudu: diagnostics, hover, completion, signature
help, rename, references, code actions, and formatting.

## Interface

`[[language]]` keys:

| Key | Value |
| --- | --- |
| `name`, `scope` | `pudu`, `source.pudu` |
| `file-types` | `["pudu"]` |
| `roots` | `["pudu.toml"]` |
| `comment-tokens` | `["//", "///"]` |
| `block-comment-tokens` | `/*` and `*/` |
| `indent` | tab width 2, unit two spaces |
| `language-servers` | `["pudu"]` |

`[language-server.pudu]`: `command = "pudu"`, `args = ["lsp"]`.

## Behaviour

- Helix matches a file by `file-types` and a project by `roots`; the server starts for the
  matched project.
- No `grammar` or `query` key is present, so Helix has no tree-sitter highlighting for Pudu.

## Prohibited Paths

- Never add a `grammar` or highlight query entry that names a grammar Pudu does not ship. Helix
  would fail to load the language's highlighting.
- Never change the server command away from `pudu lsp`; the other editors use that command, and
  the diagnostics would stop matching the compiler.

## Grill Log

- **Q:** Why is Pudu uncoloured in Helix? **A:** Helix colours only through tree-sitter grammars,
  and Pudu has no tree-sitter grammar yet. Every server feature still works, so the file sets up
  the server without a highlighting entry.
- **Q:** Why is Zed left out of the editor list? **A:** A Zed extension must ship a tree-sitter
  grammar, so Zed support waits for the same grammar that Helix needs for colour.

## Referenced by

[[Kate Syntax]] · [[src/_MOC]]
