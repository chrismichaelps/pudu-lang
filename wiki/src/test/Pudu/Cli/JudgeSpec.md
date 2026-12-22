---
type: module
path: "@root/test/Pudu/Cli/JudgeSpec.hs"
fidelity: Active
aliases: [Cli Judge Spec]
---

# Cli Judge Spec

## Purpose and interface

Specifies [[Cli Judge]]. Three properties are checked:

- Answers keep the order of the files given, whatever order their work finishes in.
- A file with a standing verdict is not worked on.
- A failure in one file's work reaches the caller.

## Grill Log

- **Q:** Why count the work done for a standing verdict instead of checking only the output? **A:**
  A skipped file and a file that was compiled again can give the same output. Counting the work
  shows that the replay was taken. _Rejected:_ comparing output alone.

## Linkage

Tests [[Cli Judge]], which relies on [[Compiler Verdict]].

[[src/test/_MOC]]
