---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_json.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, json]
aliases: [VM JSON Escaper]
---

# VM JSON Escaper

## Purpose and interface

Escapes a UTF-8 string for a JSON document, for the bytecode virtual machine. It escapes control
characters below 0x20, the double quote and the backslash.

As in the HTML escaper, the scan reads eight bytes at a time. If the input needs no escaping the
function returns -1 and writes nothing, so the caller keeps the original string. Control characters
are written as escape sequences with lowercase hexadecimal digits.

The file depends on the instruction set and operations headers.

## Grill Log

- **Q:** Why does the scan return -1 when nothing needs escaping? **A:** The caller reuses the input,
  so a string with no special characters costs no copy.
- **Q:** Why lowercase hexadecimal digits in the escapes? **A:** The file's digit table uses lowercase
  letters, so every escape has one fixed form.

## Referenced by

[[Backend Runtime]]
