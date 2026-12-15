---
type: module
path: "@root/test-fixtures/stdlib/RejectsOtherModuleMember.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, rejection, diagnostics]
aliases: [Rejects Other Module Member]
grammar: "[[grammar/pudu]]"
---

# Rejects Other Module Member

## Purpose and interface

Diagnostic fixture for a name exported by a different module. It imports `Std.Bytes` as `ByteSeq` and `Std.Crypto` as `Crypto`, then calls `Crypto.sha256Hex("a")` and `ByteSeq.sha256Hex("b")`. The file comment states that `sha256Hex` belongs to `Crypto`, and that a program cannot write it unqualified, so the help text must not suggest that it can.

## Grill Log

- **Q:** What must the help text avoid for a member of another module? **A:** The file comment says the help must not suggest an unqualified form of a name that belongs to a module, since a program cannot write it that way.

## Referenced by

[[00-INDEX]]
