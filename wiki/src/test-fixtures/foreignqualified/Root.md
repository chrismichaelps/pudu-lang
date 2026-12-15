---
type: module
path: "@root/test-fixtures/foreignqualified/Root.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, qualified]
aliases: [Foreign Qualified Root]
grammar: "[[grammar/pudu]]"
---

# Foreign Qualified Root

## Purpose and interface

Fixture that declares a local `foreign "c"` type `Box` and a foreign function `wrong` whose parameter
is the imported type `Other.Box`. `main` returns `0` and never calls `wrong`, so the file exercises
how a foreign signature refers to a type qualified by another module.

## Grill Log

- **Q:** Why is `wrong` declared but never called? **A:** The file checks the declaration of a
  foreign signature that mixes a local foreign type with a qualified one from [[Foreign Qualified Other]];
  the call path is not part of this fixture.

## Referenced by

[[Foreign Qualified Other]] · [[Testing]]
