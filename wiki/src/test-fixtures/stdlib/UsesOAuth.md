---
type: module
path: "@root/test-fixtures/stdlib/UsesOAuth.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses O Auth]
---

# Uses O Auth

## Purpose and interface

Executable fixture for the UsesOAuth surface of the standard library.

Imports:

- `import Std.Auth.OAuth as OAuth`
- `import Std.Desktop.Session as Session`
- `import Std.Http as Http`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** RFC 7636 appendix B: the S256 challenge of the specification's verifier.

## Referenced by

[[Std Auth OAuth]] · [[Std Desktop Session]] · [[Std Http]]
