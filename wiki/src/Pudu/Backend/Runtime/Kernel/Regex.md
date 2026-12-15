---
type: module
status: IMPLEMENTED
tags: [backend, runtime, kernel, regex, c11]
aliases: [Backend Runtime Kernel Regex]
---

# Pudu.Backend.Runtime.Kernel.Regex

C11 runtime kernels for `Std.Regex`: `pudu_regex_is_match` (generation-stamped Thompson NFA with literal prefix `memchr` acceleration) and `pudu_regex_find_slots` (generation-stamped PikeVM with leftmost-first capture extraction).

## Public surface

- `regexKernelParts :: [(Text, [Text], [Text])]` — provides runtime parts `"regex_core"`, `"regex_is_match"`, and `"regex_find_slots"`.

## Invariants

- Bytecode instructions are fixed-width 3-word tuples `(op, arg1, arg2)` in `Array[Int]`.
- Execution is guaranteed $O(N \cdot M)$ in subject length $N$ and bytecode size $M$ (zero exponential backtracking).
- Pure ASCII subjects execute directly on UTF-8 bytes with zero codepoint-array allocation; non-ASCII subjects decode UTF-8 into codepoints so character offsets match `Std.Text`.
- All temporary heap buffers (when program size exceeds stack fast-path thresholds) are freed before return; no warnings under `-Wall -Wextra -Werror`.

## Grill Log

- **Q:** Why use Thompson NFA + PikeVM over a flat 3-word integer bytecode instead of compiling a backtracking engine?
  **A:** Modeled on Google RE2 (`prog.h`, `nfa.cc`, `dfa.cc`): flat bytecode eliminates ADT allocation and pointer chasing, generation-stamped sparse sets guarantee $O(N \cdot M)$ worst-case time (immune to `(a+)+$` ReDoS), and `memchr` literal prefix skipping reaches multi-GB/s on non-matching text.
- **Q:** How does this stay identical to the Haskell interpreter?
  **A:** [[Pudu Eval Regex]] executes the exact same 3-word bytecode, class table, and leftmost-first PikeVM semantics.

## Referenced by

[[src/Pudu/Eval/Regex]]
