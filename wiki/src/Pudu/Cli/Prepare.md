---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Prepare.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
tags: [module, cli, prepare, cache, library]
aliases: [Pudu CLI Prepare]
---

# Pudu CLI Prepare

## Purpose and interface

Own `pudu prepare [<program>...]`: compile every module of the standard library and each program
named, and keep the products beside the library in the file [[Cache Pack]] reads. A program run
where the library was prepared compiles none of the library, and a named program starts from its
image and stores nothing.

```text
prepareLibrary :: [FilePath] -> IO ()
```

The entry is called from `app/Main.hs` after the options of `prepare` are refused. The programs are
the paths after the command name.

## Algorithm and invariants

1. The library root is the first of the library roots. When none is found the command refuses.
2. Each named program must be an existing file. Missing paths refuse together, naming each one.
3. Every file ending in the source extension under the library root is collected, in name order,
   with subdirectories visited in place.
4. Every collected module is compiled through one collecting cache, which holds the products in
   memory. Every named program is started through [[Compiler Image]], so its image is kept in the same
   pack. A file with an error prints one line on standard error and is left out. The command continues.
5. The products and images are written to the pack file in the library root, with the identity of this compiler.
   A write that fails refuses with the path and the reason.
6. The command prints the pack path, the number of products written, and the number of files.

- The command exits with status 1 on a refusal and 0 otherwise. A file that does not compile does not
  change the status.
- Only the products of clean checks are stored, so a file left out has no product and a run of it
  reports its diagnostics afresh.
- The pack is written whole or not at all, see [[Cache Pack]].

## Negative logic and edge cases

- No output, product or file is written beside a program. The only write is the pack in the library
  root.
- A cache directory is never read or written by this command.

## Dependencies and consumers

[[Compiler Cache]] (collecting cache, pack path, collected entries), [[Cache Pack]], [[Compiler
Program]], [[Pudu Version]] for the identity, [[Compiler Library]] for the roots. Entry from
[[Pudu CLI]] through `app/Main.hs`. The command's row is in [[CLI Usage]].

## Grill Log

- **Q (2026-12-24):** Why a command when the first run of a program compiles the library anyway?
  **A:** A deployed library is otherwise compiled by the first program that runs in a fresh
  environment. The command does that work once, when the library is put in place. _Rejected:_ compiling
  the library in each program's build, which repeats the same work for every program.
- **Q (2026-12-24):** Why are the named programs compiled into the same pack? **A:** A program that is
  known to run where the library is kept can have its products carried with the library, so its first
  run compiles nothing. _Rejected:_ a second pack per program, which a run would have to find.
- **Q (2026-12-24):** Why does a file with an error not stop the command? **A:** One broken file in the
  library would otherwise leave every other module without products. The file is named on standard error
  and left out, so its diagnostics come from the compiler that runs it. _Rejected:_ refusing the whole
  pack.

- **Q (2026-12-25):** Why does a named program's image go into the pack, not only its products? **A:**
  A run that starts from the image reads no module of the program, so the image must be present where the
  library is kept for that first run to compile nothing. _Rejected:_ carrying products alone, which leaves
  the start to check each module again.

## Referenced by

[[src/Pudu/_MOC]] · [[Pudu CLI]] · [[Cache Pack]] · [[Compiler Cache]]
