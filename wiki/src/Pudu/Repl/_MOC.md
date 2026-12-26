---
type: moc
tags: [moc, module]
---

# REPL Module Map

- [[Repl Input]] — when an entry at the prompt is finished, decided over real tokens.
- [[Pudu REPL]] — the `puduci` loop, prompting, continuation, and command dispatch.
- [[Repl Answer]] — terminal presentation for inspection commands and submissions.
- [[Repl Session]] — session state, entry classification, buffer assembly, and compilation.
- [[Repl Place]] — moves a prompt entry's reports to where the entry ends, keeping the first of the misplaced ones.
- [[Repl Authored]] — reads templates as written, for `:info` and `:browse`, since checking replaces them.
- [[Repl Evaluation]] — checked entry block extraction, type compatibility guards, and evaluation in context.
- [[Repl Command]] — the closed colon-command vocabulary and its abbreviations.
- [[Repl Options]] — interactive toggles (+t, +s, +trunc) controlling display and profiling.
- [[Repl Complete]] — what completes at the cursor from the text alone: commands, topics, flags, filenames, or the name pool.
- [[Repl Suggest]] — what a program entry may continue with, asked of the language server's completion engine over the session's buffer.
- [[Repl Describe]] — what the session knows about a name, for `:info`, `:kind`, and `:instances`.
- [[Repl Lookup]] — what the session and its loaded modules, and the names the compiler provides, answer for `:doc`, `:info`, and `:instances`.
- [[Repl Outline]] — compact structural rendering for `:ast`.
- [[Repl Context]] — the state every prompt command reads and writes, including the queue of waiting lines.
- [[Repl Held]] — the last result, named `it` when a later entry uses it.
- [[Repl Script]] — the queue of lines read before the terminal, for files, macros and the startup file.
- [[Repl Shell]] — host commands, the working directory and argument splitting.
- [[Repl Startup]] — startup files, the trusted working directories and their environment switches.
- [[Repl Listing]] — `:list`, the loaded source with line numbers and named declarations.
- [[Repl Uses]] — `:uses`, the lines of the loaded file and of the entered text that read a name, from the compiler's references.
- [[Repl Dispatch]] — runs one colon command against the context and reports the next session.
- [[Repl Save]] — writes a prompt session as a module, nesting a statement that binds a name again.
- [[Repl Setting]] — the settings `:set` and `:unset` change, one row each in a single table.

Dependency direction: Command/Outline/Describe/Complete support Session and
Answer; Suggest reads Session and Complete; Answer reads Session; [[Pudu REPL]] coordinates them. Terminal IO is
owned by Answer and [[Pudu REPL]], never by Session.

## Referenced by

[[src/Pudu/_MOC]] · [[Tooling]]
