---
type: script
path: "@root/test/format-command.mjs"
fidelity: Active
tags: [cli, format, gate]
aliases: [Format Command Gate]
---
# Format Command Gate

## Purpose

Runs `pudu fmt` over files it can format and files it cannot read, and checks what the command prints,
its exit status, and the bytes of every file afterwards. It is run with `node test/format-command.mjs
"$PUDU"` by the `runtime` job in [[Pudu Continuous Verification]], after the build and before the scaffold check.

## Behaviour

Each case writes three files into a temporary directory, runs the command, and reads the files back.

| Case | Command | Checked |
| --- | --- | --- |
| Check only | `pudu fmt --check` on an unformatted file | Exit 1, and the file is byte-identical afterwards. |
| Mixed set | `pudu fmt` on an unclosed text, a file that is not text, and an unformatted file | Exit 1; the unclosed text and the non-text file keep their bytes; the unformatted file is changed. |
| Formatted file | `pudu fmt --check` on the file the mixed set formatted | Exit 0. |
| Option switched off | `pudu fmt -/-chek` | Non-zero exit: a disabled option is still checked for its name. |

The script prints each failed check with the command's output. It exits 1 when any check failed and
2 when the path to the compiler is missing. Otherwise it prints that every check passed.

## Invariants

- A file the command cannot read is never written, even when other files in the same command are.
- The temporary directory is removed in every case, including a failed one.

## Negative Logic

- No check of the wording of the message. The gate asserts the status and the bytes, so a rewording
  does not fail it.
- No check of files outside the temporary directory.

## Dependencies and consumers

Depends on the compiler under test, `pudu fmt`, and on [[Std Args]] for the switched-off option. Run by
[[Pudu Continuous Verification]].

## Grill Log

- **Q:** Why does one command carry a file that cannot be read together with files that can? **A:**
  Resolved 2026-12-24. The command must keep going past a bad file, and a file it cannot read is the one
  it must not touch. A single file on its own would not show that the other files still format.
- **Q:** Why is the switched-off option tested by its name? **A:** Resolved 2026-12-24. A disabled option
  is read and checked as if enabled, so a misspelt name must still fail; a gate that only checks the
  valid spelling would let the check be skipped.

## Referenced by

[[src/test/_MOC]] · [[Pudu Continuous Verification]]
