---
type: module
status: IMPLEMENTED
tags: [backend, runtime, kernel, regex, c11]
aliases: [Backend Runtime Kernel Regex]
---

# Pudu.Backend.Runtime.Kernel.Regex

C11 runtime kernels for `Std.Regex`: `pudu_regex_is_match` (generation-stamped Thompson NFA with literal prefix `memchr` acceleration), `pudu_regex_find_slots` (generation-stamped PikeVM with leftmost-first capture extraction), and `pudu_regex_find_all_slots` (every non-overlapping match's slots in one call).

## Public surface

- `regexKernelParts :: [(Text, [Text], [Text])]` — provides runtime parts `"regex_core"`, `"regex_search"`, `"regex_is_match"`, `"regex_find_slots"`, and `"regex_find_all_slots"`. `regex_find_slots` and `regex_find_all_slots` each depend on `regex_search`.

## Shared search part

`regex_search` holds `pudu_rx_pike_add`, the `pudu_rx_search` struct, and `pudu_rx_search_open`, `pudu_rx_search_from` and `pudu_rx_search_close`. Open decodes the subject once and allocates the state tables once. `pudu_rx_search_from` runs one search from a given character position over those tables, and the generation stamp carries across searches so the tables are never cleared between them. Close releases them. The one-match kernel opens, searches once and closes. The all-matches kernel opens once, runs `pudu_rx_search_from` for each match, and writes each match's slots end to end into its result array.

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
