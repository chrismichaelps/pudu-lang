---
type: module
path: "@root/test-fixtures/stdlib/UsesCacheAndTrie.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections, cache, trie]
aliases: [Uses Cache And Trie]
grammar: "[[grammar/pudu]]"
---

# Uses Cache And Trie

## Purpose and interface

Executable fixture for `Std.LruCache` and `Std.PrefixTrie`. The file header states the checks focus on reads counting as use, capacity holding on every write, and removal returning the path that was not shared. The LRU checks cover capacity and fullness, eviction of the oldest entry, a read that makes an entry recent, a peek that does not, rewriting a key, the oldest and newest entries, zero and negative capacities, resizing, construction from pairs, and compute-on-miss. The trie checks cover exact and prefix lookup, counting and listing keys by prefix, a key that is also a prefix of another, removal that leaves the longer key intact and does not leave empty nodes, the subtree under a prefix, and the longest matching prefix.

## Grill Log

- **Q:** Why is removing the last key expected to leave the trie empty rather than holding path nodes? **A:** The file comment says removing everything gives the path back, leaving an empty trie rather than a skeleton of nodes holding nothing. The check on the emptied trie confirms it.

## Referenced by

[[00-INDEX]]
