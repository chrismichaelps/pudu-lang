---
type: moc
tags: [moc, module]
---

# REPL Module Map

- [[Repl Input]] — when an entry at the prompt is finished, decided over real tokens.
- [[Pudu REPL]] — the `puduci` loop, prompting, continuation, and command dispatch.
- [[Repl Answer]] — terminal presentation for inspection commands and submissions.
- [[Repl Session]] — session state, entry classification, buffer assembly, and compilation.
- [[Repl Evaluation]] — checked entry block extraction, type compatibility guards, and evaluation in context.
- [[Repl Command]] — the closed colon-command vocabulary and its abbreviations.
- [[Repl Options]] — interactive toggles (+t, +s, +trunc) controlling display and profiling.
- [[Repl Complete]] — what completes at the cursor from the text alone: commands, topics, flags, filenames, or the name pool.
- [[Repl Suggest]] — what a program entry may continue with, asked of the language server's completion engine over the session's buffer.
- [[Repl Describe]] — what the session knows about a name, for `:info`, `:kind`, and `:instances`.
- [[Repl Outline]] — compact structural rendering for `:ast`.

Dependency direction: Command/Outline/Describe/Complete support Session and
Answer; Suggest reads Session and Complete; Answer reads Session; [[Pudu REPL]] coordinates them. Terminal IO is
owned by Answer and [[Pudu REPL]], never by Session.

## Referenced by

[[src/Pudu/_MOC]] · [[Tooling]]
