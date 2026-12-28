# Tooling

Everything is one command: `pudu`. It checks, runs, tests, formats, and documents programs, and it speaks the language server protocol for editors.

## Commands

| Command | Does |
| --- | --- |
| `pudu run <file>` | compiles a program and runs its `main` |
| `pudu run --watch <file>` | runs it again whenever a source file it uses changes |
| `pudu run --watch --also <path> <file>` | also runs it again when anything under a path changes — pages, data, styles |
| `pudu check <file>...` | compiles files and reports diagnostics without running them |
| `pudu test [path]...` | discovers and runs test programs |
| `pudu fmt <path>...` | rewrites files in the one supported format |
| `pudu fmt --check <path>...` | reports unformatted files without changing them |
| `pudu lint <path>...` | analyzes programs, with `--fix` for safe fixes |
| `pudu expand <file>` | prints the implementations a file's `derives` produce |
| `pudu doc <file>...` | describes every name a program declares, as text, `--json`, or `--html` |
| `pudu search <query> <file>...` | finds a name, or a type shape such as `Array[a] -> a` |
| `pudu build <file>` | writes one file that runs anywhere the compiler runs (`--native`, `--target`, `--app`, `--emit-c <path>`, `--json`) |
| `pudu init [path] [--lib \| --mobile \| --plugin]` | creates a CLI app, library, cross-platform mobile app, or native plugin package |
| `pudu ios init\|build\|run\|doctor` | scaffolds, builds, launches on Simulator, or checks the iOS toolchain |
| `pudu android init\|build\|run\|doctor` | scaffolds, builds a signed APK, launches on device/emulator, or checks the Android SDK/NDK |
| `pudu plugin init <name>` | scaffolds a cross-platform native iOS/Android plugin package with tests |
| `pudu install [what]...` | adds dependencies, or installs what `pudu.lock` names — see [Dependencies](/docs/dependencies) |
| `pudu uninstall <name>...` | removes dependencies |
| `pudu update [name]...`, `pudu upgrade [name]...` | moves to newer releases within, or past, the requirements |
| `pudu login`, `pudu logout`, `pudu whoami` | stores, forgets, or names the GitHub token used to publish |
| `pudu release <version>`, `pudu search [words]` | tags and publishes a release on GitHub, or lists packages |
| `pudu deps`, `pudu tree` | show the dependencies and the whole graph |
| `pudu explain <file>` | runs a program and reports what running it cost |
| `pudu repl [file]` | starts the interactive session |
| `pudu lsp` | speaks the language server protocol over standard input and output |
| `pudu version` | prints the version |

`pudu search` has two forms. Words alone search published packages; a query followed by source paths searches those files for a declaration. With no query at all, or only whitespace, it reports `pudu search: no query given` and exits without contacting GitHub.

## Formatting

There is one format, and `pudu fmt` writes it: two-space indentation, braces on the line that opens them, and trailing commas in multiline lists. The formatter only moves whitespace — the tokens it writes are the tokens it read — so formatting never changes what a program means. `pudu fmt --check` makes a good gate in continuous integration.

## Tests

A test program is an ordinary module whose `main` builds a suite with `Std.Test` and reports it:

```pudu
module MathTest

import Std.Test as Test

/// A number added to itself.
fn double(n: Int) -> Int = n * 2

export fn main() -> Int {
  let suite = Test.suite("double", &[
      Test.that("double(21) = 42", double(21) == 42),
      Test.not("double(3) is not 3²", double(3) == 9),
    ])
  Test.report(&Test.run(&suite))
}
```

`pudu test` discovers test programs under the paths it is given and runs each one.

## Build output

`pudu build --json` writes exactly one JSON document to standard output for every artifact: a bundle, a bundle attached with `--runtime`, a host runtime-pack build, a native executable, a static library, or an application. Live progress is suppressed; warnings and diagnostics go to standard error, so a CI job can parse standard output directly.

```json
{"status":"ok","summary":"Built app","elapsedSeconds":0.6,"target":"app","modules":"8","stages":[{"name":"Parse & typecheck","ok":true,"seconds":0.3,"detail":"8 modules"},{"name":"Write bundle","ok":true,"seconds":0.1}]}
```

A failed build still writes one document, with `status: "error"`, the stages it reached, and a nonzero exit status. The diagnostics remain on standard error. The same contract covers `pudu ios build --json` and `pudu android build --json`.

A build refused before it began answers too. Asking for `--native` and `--runtime` together, for `--app` without `--native`, for an unknown `--target`, or for an unknown option writes one `status: "error"` document naming the refusal, with no stages, and exits nonzero. The reason is also on standard error, so the same command without `--json` still refuses in words alone.

```json
{"status":"error","summary":"--native compiles the program itself, so --runtime has nothing to attach; give --native alone","elapsedSeconds":0.0,"stages":[]}
```

## Diagnostics

Every diagnostic has a code, such as `E3033` for calling a member a module does not export. The code names one kind of mistake, and the message says where it happened and how to fix it.

## Execution engine

`pudu run` executes a program on the bytecode virtual machine, which includes a just-in-time compiler, and that is the default. Setting the environment variable `PUDU_VM=off` selects the tree interpreter instead, which is useful for comparing the two or for diagnosing a difference in behaviour.

## Watching a program

`pudu run --watch` starts a program again each time a `.pudu` file under its project changes, and each `--also` path adds everything under it: a site's pages, data, and stylesheets. The program is told it is being watched: `PUDU_WATCH` counts its starts from 1, and `PUDU_WATCH_CHANGED` names the files that changed before this start, one per line. A service can pass that on — this site's pages reload themselves when the count moves, and take new styles in place when a stylesheet is all that changed — with nothing to configure.

A source that does not compile leaves the running program as it is, and its errors are printed in the terminal. The errors are also written to the file that `PUDU_WATCH_PROBLEM` names, so a page served through `Std.App.Reload` shows them over itself until the source compiles again. A source the program does not use starts nothing, except a file under an `--also` path or a `pudu.toml`. A service's listening port stays open between starts, so a request sent while it starts again waits for the new start instead of being refused.

## Compiled modules are kept

Each module the compiler parses and checks without a diagnostic is kept, so the next `pudu run`, `pudu check`, or `pudu test` reads it instead of compiling it again — the standard library included. An entry is keyed by the module's text and everything it read, so an edit anywhere a module depends on compiles it again; nothing stale is ever used. Only clean products are kept, so every diagnostic comes from the compile reporting it.

The products live in the user's cache directory, `$XDG_CACHE_HOME/pudu` or `~/.cache/pudu`, under a directory named for the compiler that wrote them, so a different compiler reads none of them. `PUDU_CACHE` names another directory, and `PUDU_CACHE=off` turns keeping off. The cache is bounded and drops the entries used least recently.

## Mobile and native plugin workflows

Create and run a cross-platform native mobile app from one project:

```sh
pudu init --mobile hello-mobile
cd hello-mobile
pudu ios run
pudu android run
```

`pudu ios build` and `pudu android build` auto-discover `src/Main.pudu`, cache compiled native objects and host artifacts by content hash, and report each build stage live (pass `--json` for structured CI output or `--emit-c out.c` to inspect the emitted C11). Simulator dev builds default to fast `-O0` compilation; pass `--release` or `PUDU_OPTIMIZE=1` for size-optimized `-Os` builds.

To create a custom native plugin package without modifying the compiler:

```sh
pudu plugin init my-sensor-kit
cd my-sensor-kit
pudu test
```

See [Unsafe and foreign code](/docs/foreign-code) for the `[native.ios]` and `[native.android]` manifest format.

## Editors

`pudu lsp` is the compiler answering an editor, so the editor and `pudu check` never disagree about what a program means. It gives:

- diagnostics as you type, with the same codes and help as the command line;
- hover with the inferred type, and for a name another module exports, that module's documentation;
- go to definition, into another module's file for an imported name, to a module's file from its import, and from a method call to the method it runs — a derived method opens the derive that wrote it;
- completion of a value's fields and methods, a module's exports after `Io.`, whole module paths after `import`, a selection's names inside `import Std.List { … }`, a match arm's variants after `case`, and a record literal's unset fields inside `Point{ … }`;
- inside `impl Trait for Type { }`, the trait's unwritten members as complete methods, and a quick fix that writes every required one;
- hover, definition, and completion in derive syntax: a `derives` entry, a `derive … for` header, and a derive's `field` and `variant`;
- a finding in an imported module shown at the import that reaches it, with its help on a line of its own and its notes as links;
- signature help, references, rename, highlights, inlay hints for inferred types, the outline, workspace symbols, and formatting.

A document that is half written still gets answers: the server reads what it can of an unfinished line, and a request asked again at the same place is answered from what it already compiled. While it works it keeps reading, so a newer edit replaces an older one still waiting and a cancelled request stops its work.

The repository ships a VS Code extension in `editors/vscode` that runs the installed `pudu`. **Pudu: Restart Language Server** picks up a rebuilt compiler without reloading the window. The playground's editor asks the same server.

### Setting up an editor

Every editor below runs the same `pudu lsp`, so diagnostics, hover, completion, signature help, rename, references, formatting, inlay hints, and code actions answer the same everywhere. The setup files live under `editors/` in the repository; clone it once and point the editor at them.

```bash
git clone --depth 1 https://github.com/chrismichaelps/pudu-lang ~/.local/share/pudu-lang
```

| Editor | Colouring | Language server |
| --- | --- | --- |
| VS Code, Cursor, Windsurf, VSCodium, Antigravity | grammar and semantic tokens | the extension |
| Neovim 0.11 or later | Vim syntax and semantic tokens | `editors/vim/lsp/pudu.lua` |
| Vim 9 | Vim syntax | yegappan/lsp or vim-lsp, registered by `editors/vim` |
| Emacs 29 or later | `pudu-mode` | eglot or lsp-mode, registered by `pudu-mode` |
| Helix | none yet | `editors/helix/languages.toml` |
| Sublime Text 4 | grammar | the LSP package |
| JetBrains IDEs | grammar | the LSP4IJ plugin |
| Kate | syntax definition | the LSP Client plugin |

**VS Code and its forks.** Build the extension with `npm run package` in `editors/vscode`, then run **Extensions: Install from VSIX…**. Cursor, Windsurf, VSCodium, and Antigravity take the same `.vsix`; each keeps its own copy, so install it in every editor you use.

**Neovim.** One folder serves Vim and Neovim. In `init.lua`:

```lua
vim.opt.rtp:append(vim.fn.expand("~/.local/share/pudu-lang/editors/vim"))
vim.lsp.enable("pudu")
```

Once the server attaches, its semantic tokens colour each name by what it is.

**Vim.** In `vimrc`:

```vim
set runtimepath+=~/.local/share/pudu-lang/editors/vim
```

With yegappan/lsp or vim-lsp installed, the folder registers `pudu lsp` with it; set `g:pudu_command` to run another `pudu`. For coc.nvim, add the server to `coc-settings.json`:

```json
{ "languageserver": { "pudu": { "command": "pudu", "args": ["lsp"], "filetypes": ["pudu"], "rootPatterns": ["pudu.toml"] } } }
```

**Emacs.** In your init file:

```elisp
(add-to-list 'load-path (expand-file-name "~/.local/share/pudu-lang/editors/emacs"))
(require 'pudu-mode)
(add-hook 'pudu-mode-hook #'eglot-ensure)
```

Use `#'lsp-deferred` in place of `#'eglot-ensure` for lsp-mode; `pudu-mode` registers the server with both. Set `pudu-command` to run another `pudu`.

**Helix.** Copy the tables in `editors/helix/languages.toml` into `~/.config/helix/languages.toml`; `hx --health pudu` shows the server it found. Helix colours code through tree-sitter grammars, and Pudu has none yet, so text stays uncoloured while every server feature works.

**Sublime Text.** Copy `editors/sublime` into the Packages folder (**Preferences › Browse Packages…**) as `Pudu`, install the LSP package from Package Control, and merge `LSP-pudu.sublime-settings` into the LSP settings. `Pudu.tmLanguage` is generated from the VS Code grammar by `node editors/sublime/generate.js`.

**JetBrains IDEs.** Add the `editors/vscode` folder under **Settings › Editor › TextMate Bundles** for colouring. Install the LSP4IJ plugin, then add a language server with the command `pudu lsp` mapped to the file name pattern `*.pudu`.

**Kate.** Copy `editors/kate/pudu.xml` to `~/.local/share/org.kde.syntax-highlighting/syntax/`, enable the LSP Client plugin, and merge `editors/kate/lspclient.json` into its user server settings.

**Zed.** A Zed extension must ship a tree-sitter grammar, which Pudu does not have yet, so Zed support arrives with that grammar.
