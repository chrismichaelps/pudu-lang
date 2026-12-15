---
type: module
status: IMPLEMENTED
tags: [eval, regex, builtin]
aliases: [Pudu Eval Regex]
---

# Pudu.Eval.Regex

Interpreter builtins `regexIsMatch` and `regexFindSlots` executing the same RE2-style flat 3-word bytecode as [[Backend Runtime Kernel Regex]].

## Public surface

- `callRegexIsMatch :: Span -> [Value] -> Evaluator Value`
- `callRegexFindSlots :: Span -> [Value] -> Evaluator Value`

## Invariants

- Implements the exact same 8 opcodes (`CHAR`, `ANY`, `CLASS`, `SPLIT`, `JUMP`, `SAVE`, `ANCHOR`, `MATCH`) and leftmost-first PikeVM deduplication as the C11 kernel.
- Character positions are Unicode scalar indices matching `Std.Text`.

## Grill Log

- **Q:** Why keep both the interpreter builtin and the C11 kernel?
  **A:** Both evaluators and native C11 builds execute `Std.Regex` with identical linear-time $O(N \cdot M)$ semantics and zero divergence.

## Referenced by

[[Pudu.Backend.Runtime.Kernel.Regex]]
