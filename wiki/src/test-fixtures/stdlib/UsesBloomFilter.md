---
type: module
path: "@root/test-fixtures/stdlib/UsesBloomFilter.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections, probabilistic]
aliases: [Uses Bloom Filter]
grammar: "[[grammar/pudu]]"
---

# Uses Bloom Filter

## Purpose and interface

Executable fixture for `Std.BloomFilter`. It checks the raw constructor, the optimal constructor for 100 items at a 1 percent false-positive rate (a bit count of at least 900 and seven hash functions), insertion of text and byte values, the guarantee of no false negatives for inserted items, refusal of several absent items, union through merge and intersection through intersect, refusal of merging or intersecting filters of different sizes, and the estimated count for eight inserted items, which must fall between 6 and 10.

## Grill Log

- **Q:** Why is the absent-item check a set of specific strings rather than a rate? **A:** The file comment places the guarantee on inserted items. Absent answers are checked only for the named strings, because a filter may report a false positive for any other value.
- **Q:** What do checks 11 and 12 cover?
  **A:** an item put in twice is counted once, and on a 64-bit filter each of eight items sets exactly as
  many bits as it hashes; 12 checks.

## Referenced by

[[00-INDEX]]
