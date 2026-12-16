---
type: module
path: "@root/test/canonical-owners.mjs"
fidelity: Active
grammar: "[[grammar/pudu]]"
tags: [module, test, runtime, nominal]
aliases: [Canonical Owner Gate]
---
# Canonical Owner Gate

`node test/canonical-owners.mjs <optimized-compiler>` runs the CLI against isolated modules whose same-named record declarations implement
one trait. Both evaluator modes, both import orders, direct/generic/retained/aliased and explicit
methods must retain defining-module captures. Printed record labels and checked patterns remain
stable. Folded record constants dispatch like fresh constructions. Cache-off, cold and warm
runs agree, and warm product inode identities remain stable.
Wrong-type fixtures retain positioned static diagnostics. Native record
factories must compare equal to source reconstructions of their own fields. The FlatMap copy
literal includes the fifth field `deleted: Int`, so a native factory's record matches a
source reconstruction field for field.

## Grill Log

- **Q:** Why assert externally visible output rather than internal key encodings? **A:** The output is what a program depends on, and key encodings can change without a behavior change. Malformed fixtures stay independent of successful output, subprocess deadlines are enforced, and scratch files are removed on every exit.
- **Q:** Why must canonical identity and subject-sensitive refutability agree before evaluation? **A:** A record pattern is refutable or not according to the identity the checker uses; if the two disagreed, evaluation would proceed on a pattern classified differently. See [[Record Pattern Owner Delivery]].
- **Q:** What decides a named record pattern's classification? **A:** The checked declaration, not a global basename, so an unrelated module declaring a sum variant named Item cannot make a static Item record pattern refutable.

- **Q:** Why must the FlatMap copy literal carry `deleted`? **A:** The record has five fields, and a literal that omits one is refused by the checker. Including it keeps the copy comparable with native factory output.

## Referenced by

[[src/_MOC]] · [[Canonical Runtime Owner Delivery]] · [[Eval Install]]

## Record pattern identity (#761)

Cover dynamic record narrowing, refutable conditions, nested dynamic fields, guards/partial patterns, alias repetitions, static owner mismatch and missing dynamic fallback. Pin positioned E3001/E5001 and absence of false W5001 in both evaluators/import orders and stored-product modes.

An unrelated module declaring a named sum variant Item cannot make a static Item record pattern refutable.
