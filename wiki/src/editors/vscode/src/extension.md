---
type: module
path: "@root/editors/vscode/src/extension.js"
fidelity: Active
tags: [editor, vscode, lsp, extension]
aliases: [VS Code Extension]
---
# VS Code Extension

The activation entry point of the Pudu VS Code extension. It finds the compiler, starts `pudu lsp`
over stdio with the language client, hands it every `.pudu` document and the manifest files, and
keeps the editor's view of the server current: a status bar item shows the running version, a
command restarts the server, and changes to the compiler path or the manifests restart it. Every
documentation response the client receives passes through [[VS Code Doc Layout]] first, because the
client's `middleware` is set to `docMiddleware` from that module. The layout is a folder, so
`require("./docs")` loads its `index.js`.

## Purpose

Run the compiler's language server inside the editor, so the editor and the command line answer
from the same binary.

## Interface

Exports: `activate`, `deactivate`, `resolveServerCommand`, `expandHome`, `serverEnv`.

### Binary resolution

- `expandHome` replaces a leading `~/` (or `~\`) with the user's home directory, and a bare `~`
  with the home directory itself. Other values are returned unchanged.
- `resolveServerCommand(configured)` trims the configured `pudu.serverPath`, falling back to
  `pudu` when it is empty. Any value other than `pudu` or `pudu.exe` is an explicit path (or a
  path containing a separator) and is used as given, after `~` expansion. The default name is
  searched in each `PATH` entry, then in the standard install directories:
  `~/.local/bin`, `~/.pudu/bin`, `~/.cabal/bin`, `/opt/homebrew/bin`, `/usr/local/bin`. On Windows
  the names tried are `pudu.exe`, `pudu.cmd` and `pudu`, and the directories are
  `%LOCALAPPDATA%\pudu\bin`, `~/.local/bin` and `~/.pudu/bin`. A candidate counts only if it is a
  file and is executable (Windows skips the execute check). When nothing is found the expanded
  name is returned, and the launch fails into the error prompt below.
- `serverEnv(resolved)` returns a copy of the environment whose `PATH` begins with the resolved
  binary's directory, then the standard install directories, then the existing `PATH`, with
  duplicates removed.

### Activation

`activate(context)` runs once. A second activation returns without effect. It creates the
`Pudu` output channel and a right-aligned status bar item whose command is `pudu.restartServer`,
registers that command, and subscribes to three events:

- the active editor changes: when a client is running, the status bar shows `Pudu <version>` and
  is visible only while a `pudu` document is active;
- `pudu.serverPath` changes: the server restarts, since a new compiler path names a different
  server;
- disposal of the extension: the server stops.

Then it calls `start()`.

### Start and stop

`start()` resolves the binary, writes the chosen command to the output channel, and sets the
status bar to `Pudu (starting…)`. It creates two file system watchers: `**/*.pudu`, and
`**/{pudu.toml,pudu.lock}`. A change, creation or deletion of a manifest schedules a restart
after a 400 ms quiet period, and a burst of manifest events inside that period becomes one restart.

The client runs `<resolved> lsp` with stdio transport, the same command for run and debug. Its
document selector covers `file` and `untitled` documents whose language is `pudu`, and it
synchronises the two watchers and writes to the output channel.

On success the client is kept, the output channel records `Ready` with the version, and the status
bar shows the version and the resolved path. On failure the watchers are disposed, the status bar
shows `Pudu (stopped)`, and an error message offers `Open Output` (which shows the channel) and
`Configure Path` (which opens the `pudu.serverPath` setting).

`stop()` clears any pending manifest restart, disposes the watchers, and stops the client. It
does nothing when no client is running. `restart()` runs `stop()` and then `start()`.
`deactivate()` runs `stop()`.

### Commands and settings

| Item | Source | Effect |
| --- | --- | --- |
| `pudu.restartServer` | command | Restarts the server. Also the status bar item's click action. |
| `pudu.serverPath` | setting | The compiler to run, default `pudu`. A change restarts the server. |
| `pudu.trace.server` | setting | Declared in `package.json` and read by the language client itself, which traces `<client id>.trace.server` for the client created with id `pudu`; `src/extension.js` needs no code for it. |

## Negative Logic (Prohibited Paths)

- Never run a second server. A second activation returns early, so the first server is never left
  without a stop.
- Never guess a compiler. The resolved command is either an explicit path, a `pudu` found on the
  search list, or the bare name, which then fails with the error prompt.
- Never open a second output channel. Restarts append to the one `Pudu` channel so the reader keeps
  the earlier lines.
- Never analyse source here. The server is the compiler itself, so the editor cannot disagree with
  the command line about what a program means.

## Grill Log

- **Q:** Why search the standard install directories when `PATH` already lists the binary? **A:**
  GUI editors on macOS and Linux often start with a minimal `PATH` that omits `~/.local/bin`. A
  freshly installed compiler in those directories would otherwise fail to launch after an upgrade.
- **Q:** Why restart on a change to `pudu.serverPath` and on manifest changes? **A:** A new compiler
  path names a different server, so the running one is stale. A change to `pudu.toml` or
  `pudu.lock` can change the packages the server resolves, and the quiet period joins the events a
  single write produces into one restart.

## Referenced by

[[VS Code Grammar]] · [[VS Code Doc Layout]] · [[Lsp Server]] · [[src/_MOC]]
