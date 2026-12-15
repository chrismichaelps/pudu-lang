---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignBytesSlot.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Foreign Bytes Slot]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Bytes Slot

## Purpose and interface

Refusal fixture for a foreign parameter that lets a library write into a run of bytes. The function `writingInto` declares `out into: Bytes` over `pudu_ffi_cpp_box_read`. The file's comment explains that a run of bytes crosses as lent and read-only, and a slot is the other direction, so admitting one would let a library write into storage the language holds as unchanging.

## Grill Log

- **Q:** Why is the bytes parameter read-only even though the library could write to it? **A:** The language reads the value as unchanging afterwards. A library that wrote into it would change a value that nothing downstream could detect, so the direction is refused at the declaration.

## Referenced by

[[00-INDEX]]
