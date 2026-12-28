---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_text.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, text]
aliases: [VM Text Header]
---

# VM Text Header

## Purpose and interface

The text helpers of the bytecode virtual machine. It writes an integer or a `Bool` as text into the arena, reads a whole number back from text, and counts
the characters of UTF-8 text. It depends on the arena header for allocation and on the value header for the value
layout.

Operations:

- `pudu_val_text_of` writes an integer, signed or unsigned, or a `Bool`, as text into the arena. STR_OF (72) calls it.
- `pudu_text_scalars` counts the characters of a UTF-8 text. STR_SCALARS (73) calls it for `Str.length()`.
- `pudu_val_whole` reads a whole number from text as an Option. STR_TO_INT (77) calls it for `text.toInt()`. An optional `+`
  or `-`, then one or more digits, is read. Any other byte, no digits, or a value outside the 64-bit signed range answers
  `None`. It writes nothing to the arena.

The arena keeps the counts of the last 8 texts of 64 bytes or more. A loop that tests an index against
`text.length()` on the same text counts it once, and reuses the count on each later turn. Giving memory back with
ARENA_RESET forgets every stored count, because the texts they describe are no longer in the arena.

## Grill Log

- **Q:** Why cache counts only for texts of 64 bytes or more? **A:** A short text is counted in a few steps, and a
  cache entry for it costs more than the count. A long text is the one a loop tests repeatedly.
- **Q:** Why 8 entries? **A:** A loop tests one or two texts at a time. A small fixed table keeps the lookup to a
  short scan with no allocation.
- **Q:** Why forget the counts on a reset? **A:** A reset frees the texts the counts describe. A count kept after the
  reset would name a text that no longer exists at that position.

## Referenced by

[[Backend Runtime]] · [[pudu-vm-arena]] · [[pudu-vm-core]] · [[Eval Vm Tagged Text]]

## Writing a scalar after a text (#1414)

`pudu_scalar_text` writes a scalar's text to the end of a buffer and answers where it begins. `pudu_val_text_of` uses it
for STR_OF. `pudu_val_append` writes a left string with bytes after it: it extends the left string in place when
`pudu_arena_extend` accepts it, which is when the left string ends at the arena top, and otherwise copies both into a new
allocation. The STR_PUT instructions (86 to 89) and STR_CONCAT both use it. The form word is a 32-bit value here, so the
character form (3) is written by `pudu_character_text` and every other form by the integer path.

Resolved 2026-12-25, refs #1414.

- **Q:** Why return the start of the text and not the text? **A:** The caller appends the bytes or copies them, so the
  helper writes into the caller's buffer and avoids a second buffer.
- **Q:** Why does the in-place path need the arena top? **A:** Only the string at the top can grow without moving a string
  that another register still reads.
