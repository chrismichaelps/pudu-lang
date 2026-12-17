---
type: module
path: "@root/test-fixtures/stdlib/UsesJwt.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, security]
aliases: [Uses Jwt]
---

# Uses Jwt

## Purpose and interface

Checks token claims given both a subject and an issuer through the trait rather than the type, so a helper that sets claims does not need to name the token kind.

## Grill Log

- **Q:** Why go through the trait? **A:** A helper that adds claims does not need to name which token type it is working on.

## Referenced by

[[00-INDEX]]
