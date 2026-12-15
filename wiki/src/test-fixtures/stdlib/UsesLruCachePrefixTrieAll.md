---
type: module
path: "@root/test-fixtures/stdlib/UsesLruCachePrefixTrieAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Lru Cache Prefix Trie All]
---

# Uses Lru Cache Prefix Trie All

## Purpose and interface

Checks every export of the least-recently-used cache and the prefix trie. Reading counts as use, and each check reads the key order back so a cache that recorded writes but not reads is caught. A value made on a miss is checked by giving the maker a different answer from the stored one.

## Grill Log

- **Q:** Why compare key order after each read? **A:** A cache that does not count reads answers every value correctly while discarding the entry the program needs.

## Referenced by

[[00-INDEX]]
