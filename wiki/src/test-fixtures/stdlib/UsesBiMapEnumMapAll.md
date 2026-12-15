---
type: module
path: "@root/test-fixtures/stdlib/UsesBiMapEnumMapAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections]
aliases: [Uses BiMap EnumMap All]
grammar: "[[grammar/pudu]]"
---

# Uses BiMap EnumMap All

## Purpose and interface

Executable fixture for `Std.BiMap` and `Std.EnumMap`. The file header states that every check asks both directions of a pairing and that adding a pair whose right side is taken must displace the old pair. For `BiMap` it checks lookups in both directions, insertion with displacement and the checked form that refuses, removal from either side, flipping, conversion to a plain map, construction from pairs, merge, filter, fold, and the all and any predicates. For `EnumMap` it checks a map over a fixed domain of keys, reading, writing (a key outside the domain changes nothing), adjusting, mapping, folding, combining with another map, and conversion to a plain map.

## Grill Log

- **Q:** Why does the fixture check that a key outside an enumerated domain changes nothing? **A:** The file header describes the second map as built over a settled domain, so the domain does not move. Writing a key outside it leaves the values and key order exactly as they were.

## Referenced by

[[00-INDEX]]
