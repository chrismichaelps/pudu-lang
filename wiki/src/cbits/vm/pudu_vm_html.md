---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_html.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, html]
aliases: [VM HTML Escaper]
---

# VM HTML Escaper

## Purpose and interface

Escapes HTML special characters in UTF-8 text for the bytecode virtual machine. The characters are
`&`, `<`, `>`, `"` and `'`.

The scan reads eight bytes at a time as one 64-bit word. If no byte in the source needs escaping,
the function returns -1, and the caller reuses the original string without copying or allocating.
Otherwise the escaped text is written to the destination.

The file depends on the instruction set and operations headers.

## Grill Log

- **Q:** Why return -1 rather than the escaped length when nothing changes? **A:** The caller can
  then keep the original string, so the common case of plain text costs no copy.
- **Q:** Why scan eight bytes at a time? **A:** Most text has no special character, and a word-wide
  test rules out eight bytes per step.

## Referenced by

[[Backend Runtime]]
