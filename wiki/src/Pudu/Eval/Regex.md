---
type: module
status: IMPLEMENTED
tags: [eval, regex, builtin]
aliases: [Pudu Eval Regex]
---

# Pudu.Eval.Regex

Interpreter builtins `regexIsMatch`, `regexFindSlots` and `regexFindAllSlots` executing the same RE2-style flat 3-word bytecode as [[Backend Runtime Kernel Regex]].

## Public surface

- `callRegexIsMatch :: Span -> [Value] -> Evaluator Value`
- `callRegexFindSlots :: Span -> [Value] -> Evaluator Value`
- `callRegexFindAllSlots :: Span -> [Value] -> Evaluator Value`

## Invariants

- Implements the exact same 8 opcodes (`CHAR`, `ANY`, `CLASS`, `SPLIT`, `JUMP`, `SAVE`, `ANCHOR`, `MATCH`) and leftmost-first PikeVM deduplication as the C11 kernel.
- Character positions are Unicode scalar indices matching `Std.Text`.
- `subjectOf` builds a `Subject` (length and code points) once. `searchFrom` runs one search over it, and `runFindSlots` and `runFindAllSlots` both use it, so a find-all call unpacks the subject once rather than once per match.

## Grill Log

- **Q:** Why keep both the interpreter builtin and the C11 kernel?
  **A:** Both evaluators and native C11 builds execute `Std.Regex` with identical linear-time $O(N \cdot M)$ semantics and zero divergence.
- **Q:** Why does findAll make one kernel call?
  **A:** One call per match re-read the whole subject each time, so the work grew with matches times subject length; the find-all kernel decodes the subject and allocates its tables once and runs every search over them.

## Referenced by

[[Pudu.Backend.Runtime.Kernel.Regex]]
