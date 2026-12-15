---
type: module
path: "@root/test/Pudu/Frontend/ParserBlockSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, block]
aliases: [Parser Block Spec]
---

# Parser Block Spec

## Purpose and interface

Tests for block parsing: statement order, the trailing expression that becomes the block result,
statement boundaries, continuation across lines, returns, loops, jumps, destructuring bindings, and
recovery. Each case renders the block to a compact shape string and checks it with exact diagnostic codes.
The spec checks that:

- a block holds its statements in order and promotes a final unterminated expression to its result
- a line break ends a statement, and a line that opens with `-` starts a new statement
- a line opening with `(` after a name is not read as a call
- a trailing binary operator or a leading member access continues the statement
- a leading operator with no prefix form continues the line above, while a mixed chain of leading
  operators with prefix forms is refused once with E1055
- `return` takes a value only when the value is on the same line
- a binding may take a record, tuple, or sequence apart, and a pattern that can fail requires an `else`
  fallback (E1059 without one, E1057 when the fallback pattern cannot fail)
- an unclosed block is reported with E1000, and an unrecognised statement with E1040 at its offset
- two statements on one line are reported once with E1049, however many are crowded together
- a long statement list is kept whole, and a flood of braces reports the nesting budget once with E1099

Exports `parserBlockProperties`.

## Grill Log

- **Q:** Why is a line-leading `-` a new statement but a line-leading `+` continues the line above?
  **A:** A `+` cannot begin an expression, so it can only be a continuation. A `-`, `&`, or `*` also begins a
  prefix expression, so the parser reads it as a new statement and refuses the ambiguous chain with a
  diagnostic that suggests parentheses.
- **Q:** Why is the two-statements-on-one-line diagnostic reported only once? **A:** Recovery has already
  reported the earlier problem, so the rule stays quiet for the rest of the line. This keeps one mistake
  from becoming many diagnostics.

## Referenced by

[[00-INDEX]]
