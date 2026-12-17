---
type: module
path: "@root/editors/vim/indent/pudu.vim"
fidelity: Active
tags: [editor, vim, neovim, indent]
aliases: [Vim Indent]
---
# Vim Indent

The indentation script for `pudu` buffers. It defines `PuduIndent(lnum)`, an indent expression
that computes each line's indent from the bracket depth of the code above it, and it lists the
keys that re-indent the current line when typed.

## Purpose

Indent Pudu code by bracket nesting, so a block's body sits one level in and its closing bracket
returns to the level of the line that opened it.

## Interface

- `PuduIndent(lnum) abort`, set as `indentexpr`.
- `indentkeys=0{,0},0),0],!^F,o,O` re-indents when a closing bracket is typed at the start of a
  line, and on `o`, `O`, and `<C-F>`.
- `b:undo_indent` restores `indentexpr` and `indentkeys`.

## Algorithm

1. Find the nearest non-blank line above `lnum`. With none, the indent is 0.
2. Strip a trailing `//` comment from that line, so a comment's brackets do not count.
3. Start from the previous line's indent.
4. If the stripped line ends in an opening `{`, `(`, or `[` (allowing trailing spaces), add one
   `shiftwidth()`.
5. If the current line begins with `}`, `)`, or `]` (after spaces), subtract one `shiftwidth()`.
6. Return the result clamped to zero or more.

## Behaviour

- The function is defined only once, so reloading the file does not redefine it.
- `b:did_indent` makes the buffer-local setup run once per buffer.

## Prohibited Paths

- Never count brackets inside strings or block comments. The rule reads only the line's end and
  its first character, so it stays a line-level rule and does not parse the text.
- Never go below column zero. The final `max` makes a stray closing bracket on the first line
  harmless.

## Grill Log

- **Q:** Why indent by bracket depth and not by a syntax-aware parse? **A:** A line-level rule is
  enough for the block forms Pudu uses, and it needs no state from earlier lines beyond the
  previous non-blank line.
- **Q:** Why strip only `//` comments? **A:** Line comments end the line, so any bracket after
  them is text. Block comments can span lines, and the rule accepts a misindent there rather than
  tracking comment state.

## Referenced by

[[Vim Filetype Plugin]] · [[Vim Filetype Detection]] · [[src/_MOC]]
